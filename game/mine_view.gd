extends Node3D
## Perspective mine diorama. Static cells are only replaced when terrain changes.
signal follow_context_changed
signal miner_toss_landed(cell: Vector2i)
signal tile_pressed(cell: Vector2i)
signal construction_hint_changed(reason: String, allowed: bool)
signal drill_helper_pressed(cell: Vector2i)
signal vehicle_pressed(index: int)
signal mobile_mining_toggled(index: int)
signal parked_vehicle_pressed(cell: Vector2i)
signal miner_pressed(index: int)
signal crew_box_selected(count: int)
signal miner_footfall(cell: Vector2i, kind: String)
signal grinder_footfall(index:int,cell:Vector2i)
signal pile_command(cell: Vector2i)
signal specimen_command(cell:Vector2i,kind:String)
var specimen_picker:Callable
signal rubble_command(cell: Vector2i)
signal truck_target_pressed(cell:Vector2i)
var truck_load_aim:=false
signal ground_command(cell: Vector2i)

const ShovelStroke := preload("res://game/visual/shovel_stroke.gd")
const ClassicCrystal := preload("res://game/visual/classic_energy_crystal_art.gd")
const PcTempo := preload("res://game/pc_tempo.gd")
const WorkerActivity := preload("res://game/worker_activity.gd")
const DRIVEABLE := ["small_digger","granite_grinder","small_truck","rapid_rider","hover_scout","tunnel_scout","loader_dozer","cargo_carrier","chrome_crusher","small_laser_cutter","large_laser_cutter"]
const CHROME_CRUSHER_ART := preload("res://game/visual/chrome_crusher_model.gd")
const SMALL_CUTTER_ART := preload("res://game/visual/small_laser_cutter_model.gd")
const LARGE_CUTTER_ART := preload("res://game/visual/large_laser_cutter_model.gd")
const SLUG_REPELLENT_ART := preload("res://game/visual/slug_repellent_art.gd")
const TUNNEL_TRANSPORT_WRECK := preload("res://game/assets/vehicles/tunnel_transport.glb")
const CARGO_BED := ["small_truck","rapid_rider","small_digger"]
const DRILL_RIG := ["small_digger","granite_grinder"]
const DOCK_ART := preload("res://game/visual/water_dock_art.gd")
const REINFORCEMENT_LIGHT := preload("res://game/visual/miner_teleport_arrival.gd")
const VEHICLE_ARRIVAL := preload("res://game/visual/vehicle_arrival.gd")
const POWER_BAY_AUX_MODEL := preload("res://game/assets/buildings/power_bay_aux.glb")
const POWER_TIER_II_MODEL := preload("res://game/assets/buildings/power_tier_ii.glb")
const RESERVE_CONTACT_ART := preload("res://game/visual/reserve_contact_art.gd")
const INDUSTRIAL_MOTION := preload("res://game/visual/industrial_motion.gd")
const CARRY_RESOURCE := preload("res://game/visual/pile_art.gd")
const DAMAGE_MARKER := preload("res://game/visual/structural_damage_marker.gd")
const COLLAPSE_FX := preload("res://game/visual/collapse_fx.gd")
const CEILING_FX := preload("res://game/visual/ceiling_collapse_fx.gd")
const EROSION_SHADER := preload("res://game/visual/erosion_cracks.gdshader")
const DISCOVERY_SHADER := preload("res://game/visual/discovery_sweep.gdshader")
const UNKNOWN_CAP_ART := preload("res://game/visual/unknown_cap_art.gd")
const UNKNOWN_SHADER := preload("res://game/visual/unknown_cave.gdshader")
const VOLCANIC_GEOLOGY := preload("res://game/visual/volcanic_geology.gdshader")
const FROZEN_GEOLOGY := preload("res://game/visual/frozen_geology.gdshader")
const UNKNOWN_STRATA := preload("res://game/visual/cave_stone.png")
const DISCOVERY_FLOORS := ["floor","rubble","base"]
const DISCOVERY_LIFETIME := 1.30
const DISCOVERY_ROCK := preload("res://game/visual/discovery_rock.gdshader")
const MOLTEN_LAVA_SHADER := preload("res://game/visual/moltencore_lava.gdshader")
const WATER_SHADER := preload("res://game/visual/navigable_water.gdshader")
const CURRENTS := preload("res://game/visual/liquid_currents.gd")
const CAMERA_ORBIT := 0.62
const CAMERA_DRAG_RAD_PER_WIDTH := TAU * 0.95
const CAMERA_KEY_TAP := 0.075
const CAMERA_KEY_RATE := 0.60
const CAMERA_KEY_HOLD_DELAY := 0.18
const EDGE_PAN_DWELL := .16
const EDGE_PAN_RAMP := .78
const EDGE_PAN_START := .085
const EDGE_PAN_MAX := .21
const CAMERA_ELEVATION := 0.84
const VEHICLE_TARGET_SIZE := {
	"small_digger":Vector3(0.94,0.82,1.96),
	"granite_grinder":Vector3(0.97,1.23,2.25),
	"small_truck":Vector3(0.94,0.82,1.88),
	"rapid_rider":Vector3(0.91,0.67,1.44),
	"hover_scout":Vector3(0.94,0.74,0.96),
	"tunnel_scout":Vector3(1.02,0.91,1.30),
	"loader_dozer":Vector3(1.06,1.02,1.99),
	"chrome_crusher":Vector3(1.20,1.02,2.14),
	"small_laser_cutter":Vector3(0.94,0.77,1.29),
	"large_laser_cutter":Vector3(1.17,1.11,1.86),
}
const VEHICLE_MASS_EXCLUDED := ["Cargo","CrystalLoad","OreLoad","Passenger"]
const ADJACENT: Array[Vector2i] = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const WALL_BRACE_ART := preload("res://game/visual/wall_brace_art.gd")
const FENCE_ART := preload("res://game/visual/fence_art.gd")
const FREEZER_PULSE_ART := preload("res://game/visual/freezer_pulse_art.gd")
const FREEZE_SHELL_ART := preload("res://game/visual/freeze_shell_art.gd")
const FENCE_SHOCK_ART := preload("res://game/visual/fence_shock_art.gd")
const BAT_ART := preload("res://game/visual/cave_bat_art.gd")
const SLUG_ART := preload("res://game/visual/slimy_slug_art.gd")
const MONSTER_ART := preload("res://game/visual/rock_monster_art.gd")
const CAVERN_ART := preload("res://game/visual/cavern_art.gd")
const INDUSTRIAL_ART := preload("res://game/visual/industrial_art.gd")
const FULL_POWER_ACTIVITY := preload("res://game/visual/full_power_activity.gd")
const CREW_ART := preload("res://game/visual/crew_art.gd")
const TruckMotion := preload("res://game/visual/truck_motion.gd")
const VehicleUpgrade := preload("res://game/visual/vehicle_upgrade_art.gd")
const RechargeArt := preload("res://game/visual/recharge_seam_art.gd")
const MinerToolArt := preload("res://game/visual/miner_tool_art.gd")
const MinerWalkArt := preload("res://game/visual/miner_walk_art.gd")
const GrinderWalkArt := preload("res://game/visual/grinder_walk_art.gd")
const EarthmoverMotion := preload("res://game/visual/earthmover_motion.gd")
const ScoutFlightArt := preload("res://game/visual/scout_flight_art.gd")
const WatercraftMotion := preload("res://game/visual/watercraft_motion.gd")
const MinerTaskPose := preload("res://game/visual/miner_task_pose_art.gd")
const MinerDrillFX := preload("res://game/visual/miner_drill_fx.gd")
const EngineerMark := preload("res://game/visual/engineer_badge.gd")
const GeologyArt := preload("res://game/visual/geological_center_art.gd")
const MiningLaserArt := preload("res://game/visual/mining_laser_model.gd")
const SuperTeleportArt := preload("res://game/visual/super_teleport_art.gd")

var cam := Camera3D.new()
var view_mode := "top"
var camera_worker := 0
var _follow_snap := true
var _follow_body: Node3D
var _follow_body_pose_yaw := 0.0
var _cursor_heading_owner := -1
var _cursor_heading := 0.0
var _follow_yaw := 0.0
var cavern_art
var _volcanic_geology := false
var _volcanic_materials: Array[ShaderMaterial] = []
var _frozen_geology := false
var _frozen_materials: Array[ShaderMaterial] = []
var industrial_art
var _engineer_mark := EngineerMark.new()
var _freezer_pulse_art := FREEZER_PULSE_ART.new()
var _pusher_pulse_art := FREEZER_PULSE_ART.new(true)
var _light_guard_pulse_art := FREEZER_PULSE_ART.new(false,true)
var _freezer_pulses: Dictionary = {}
var _freeze_shell_art := FREEZE_SHELL_ART.new()
var _carry_art := CARRY_RESOURCE.new()
var _geology_art := GeologyArt.new()
var _super_teleport_art := SuperTeleportArt.new()
var _miner_tools := MinerToolArt.new()
var _miner_walk := MinerWalkArt.new()
var _grinder_walk:=GrinderWalkArt.new()
var _miner_task_pose := MinerTaskPose.new()
var _miner_drill_fx := MinerDrillFX.new()
# Render-only memory of the last paused drill impact. Resuming at the same
# five-strikes-per-unit slot does not create a duplicate contact burst.
var _held_drill_slots:Dictionary={}
var _rig_cuttings := MinerDrillFX.new()
var _recharge_art := RechargeArt.new()
var _recharge_nodes: Dictionary = {}
var _slug_hole_art:=preload("res://game/visual/slug_hole_art.gd").new()
var _slug_holes:Dictionary={}
var _vehicle_upgrade := VehicleUpgrade.new()
var allow_vehicle_pick := true
var allow_drill_helper_pick := false
var selected_vehicle := -1
var selected_parked_vehicle := Vector2i(-1,-1)
var moored_rapid_riders := {}
var selected_miner := -1
var crew_box_enabled := false
var crew_pointer_blocked: Callable
var crew_box_indices: Array[int] = []
var _crew_box_drag_id := 0
var _crew_box_pending := false
var _crew_box_moved := false
var _crew_box_start := Vector2.ZERO
var _crew_box_end := Vector2.ZERO
var _crew_box_overlay := Control.new()
var _crew_box_frames: Dictionary = {}
var _crew_vitals: Dictionary = {}
var crew_vitals_enabled := false
var _crew_action_icons:Dictionary={}
var selected_structure := Vector2i(-1,-1)
var selected_terrain:=Vector2i(-1,-1)
var terrain_context_enabled:=false
var terrain_context_legacy_road:=false
var _terrain_selector:Node3D
var single_cell_placement_mode := "":
	set(value):
		if single_cell_placement_mode != value:
			single_cell_placement_mode = value
			_set_construction_hint()
var _construction_hint_text := ""
var _construction_hint_allowed := false
var dock_preview_enabled := false
var dock_preview_facing := Vector2i.RIGHT
var full_power_preview:=false
var full_pad_preview:=false
var _dock_preview := {}
var _structure_selector: Node3D
var _miner_selector: Node3D
var _movement_target: Node3D
var _movement_marks: Array[Node3D] = []
var _lesson_arrow: Label3D
var _lesson_beacon: Node3D
var _pickup_gesture := false
var _rubble_gesture_miner := -1
var _right_held := false
var _right_pan_started := false
var _right_start := Vector2.ZERO
var _vehicle_selector: Node3D
var _pick_distance_sq := INF
var _fence_art := FENCE_ART.new()
var _fence_shock_art := FENCE_SHOCK_ART.new()
var _fence_contacts:Dictionary={}
var _fence_spans:Dictionary={}
var _brace_art := WALL_BRACE_ART.new()
var _wall_armor := {}
var _reinforcing_marks := {}
var _brace_installations := {}
var _reinforcement_warning: Node3D
var _arrival_effects: Array[Node3D] = []
var _land_vehicle_arrivals:Dictionary={}
var _empty_vehicle_arrivals:Dictionary={}
var _building_departures:Dictionary={}
var _departure_shimmers:Array[Dictionary]=[]
var _field_impulses:Array[Dictionary]=[]
const MOBILE_PULSE_SECONDS:=4./30.
const SONIC_WAVE_SECONDS:=13./30.
const DEPARTURE_FX_SECONDS:=.52*PcTempo.CLOCK_RATE
var _manual_drop_poses:Dictionary={}
var _bat_flock_contacts:Dictionary={}
var _bat_panic_poses:Dictionary={}
const TOSS_LANDING_AT := .60
var _miner_landing_art := preload("res://game/visual/miner_landing_art.gd").new()
var _rock_miner_tosses:Dictionary={}
var _rock_toss_restore:Dictionary={}
var _spider_slip_poses:Dictionary={}
var _monster_art = MONSTER_ART.new()
var _slug_art = SLUG_ART.new()
var _bat_art = BAT_ART.new()
var _drain_marks := {}
var _hq_marker: Node3D
var _monster_models := {}
var _dock_art := DOCK_ART.new()
var crew_art
var focus_cells := Vector2.ZERO
var _unknown_cap: MeshInstance3D
var _unknown_art := UNKNOWN_CAP_ART.new()
var _unknown_signature := -1
var _unknown_generation := -1
var _auto_frame := true
var _scroll_zoom_chosen := false
var _orbit_chosen := false
var _manual_pan_chosen := false
# Presentation-only navigation epoch; not gameplay or a save field.
var camera_navigation_serial:=0
var _revealed_count := -1
var _target_center := Vector3.ZERO
var keep_shore_work_scale := false
var frame_scale_for_power_mission := false
var frame_scale_for_drill_lesson := false
var practice_opening_zoom := 1.0
var practice_opening_orbit := CAMERA_ORBIT
var practice_opening_pan := Vector3.ZERO
var lesson_display_cell := Vector2i(-1,-1)
var field_tools_lesson := false
var top_camera_elevation := CAMERA_ELEVATION
var _practice_zoom_out := false
var _practice_opening_pending := false
var _target_extent := Vector2.ZERO
var _wall_cutaway := {}
var _wall_cutaway_signature := -1
var _terrain_cells_snapshot: Dictionary = {}
var _terrain_reveal_snapshot: Dictionary = {}
var _terrain_rubble_snapshot: Dictionary = {}
var _terrain_crystal_snapshot:Dictionary={}
var _shore_grade_snapshot:Dictionary={}
var _terrain_ore_snapshot:Dictionary={}
var _terrain_fog_snapshot := false
var _terrain_revision := 0
var terrain := {}
var _sonic_devices: Dictionary = {}
var _water_materials := {}
var _liquid_clock := -1.0
var _pending_liquid_history:Dictionary = {}
var _wake_strength := 0.0
var _wake_ship := Vector4(0.0,0.0,0.0,1.0)
var _wake_geometry := Vector2(.64,.27)
var _lava_materials := {}
var _liquid_flow := {}
var _liquid_dirty := true
var _unknown_material := ShaderMaterial.new()
var _discovery_pending := []
var _discovery_waves := []
var _survey_seam := Vector2i(-1,-1)
var _survey_marker: Node3D
var _erosion_marks := {}
var _rubble_tiers := {}
var _collapse_art := COLLAPSE_FX.new()
var _collapse_warnings := {}
var _collapse_bursts := []
var _wall_stress := {}
const WALL_STRESS_SHADER := preload("res://game/visual/wall_stress.gdshader")
var _ceiling_art := CEILING_FX.new()
var _ceiling_warnings: Dictionary = {}
var _ceiling_bursts: Dictionary = {}
var _erosion_plane := PlaneMesh.new()
var kinds := {}
var topology := {}
var markers := {}
var blast_marks := {}
var roads := {}
var buildings := {}
var _experimental_plant_sites := {}
var _full_power_sites:Dictionary={}
var _geology_sites := {}
var _refinery_sites := {}
var _super_sites := {}
const WorkshopHoist:=preload("res://game/visual/workshop_hoist.gd")
var _damage_markers: Dictionary = {}
var _repair_jobs: Dictionary = {}
const BUILDING_ASSEMBLY = preload("res://game/visual/pad_assembly.gd")
var _assembly_jobs: Dictionary = {}
var _prior_assembly_sites: Dictionary = {}
var _instant_assembly_sites: Dictionary = {}
var _construction_spots: Dictionary = {}
var _assembly_clearance: Dictionary = {}
# Six perimeter slots keep a full crew visibly separated; the centre
# is a seventh fallback for unusually busy foundations.
const CONSTRUCTION_SPOT_ORDER := [0,2,4,1,3,5,6]
const CONSTRUCTION_SPOT_RADIUS := .38
var _barrier_cargo_art = preload("res://game/visual/construction_art.gd").new()
var _refinery_glows: Dictionary = {}
var fleets := {}
# Only surveyed rigs enter the scene or participate in ray picking.
var parked: Dictionary = {}
var rescue := {}
var abandoned: Node3D
var _unclaimed_carrier: Node3D
var arachnids: Array[Node3D] = []
var orbit := CAMERA_ORBIT
var edge_pan_enabled := true:
	set(value):
		edge_pan_enabled=value
		if not value:_reset_edge_pan()
var field_hints_enabled:=true:
	set(value):
		field_hints_enabled=value
		_hide_field_tip()
var _edge_pointer_seen := false
var _edge_vector := Vector2.ZERO
var _edge_age := 0.0
var orbit_speed_scale := 1.0
var _orbit_hold_age := 0.0
var _orbit_key_direction := 0
var orbit_input_blocked := false:
	set(value):
		orbit_input_blocked = value
		if value:
			_reset_edge_pan()
			_cancel_right_gesture()
			_update_keyboard_orbit(0, 0.0)
			_set_construction_hint()
var _industrial_motion := INDUSTRIAL_MOTION.new()
var _pending_industrial_history:Dictionary={}
var _mining_visuals:Array[Node3D]=[]
const STATIONARY_PULSE_SECONDS:=4./30.
var animation_paused := false:
	set(value):
		var changed:=animation_paused!=value
		animation_paused = value
		if changed and value:_rig_cuttings.clear()
const DepotReceipt=preload("res://game/visual/depot_receipt_art.gd")
var _depot_receipt := DepotReceipt.new()
var _field_store_receipts:Dictionary={}
var _idle_fallback_time := 0.0
var miners: Array[Node3D] = []
var mats := {}
var meshes := {}
var size_cells := Vector2i.ZERO
var hover: Node3D
var zoom := 1.0
var center := Vector3.ZERO
var pan := Vector3.ZERO
# Scoped to normal top-view dig/select tool. Never queries a navigation graph.
var _field_tip := Label.new()
var _tip_due := 0
var _tip_position := Vector2.INF
var _tip_cell := Vector2i(-200,-200)
var _tip_cam := Transform3D()
var _tip_state := -1
var _worker_names:Dictionary={}
var _tip_unit_index := -1
var _tip_unit_since := 0
var _tip_building_cell := Vector2i(-1,-1)
var _tip_building_since := 0
const UNIT_OVERVIEW_DELAY_MS := 350

var last_mouse := Vector2(-100,-100)
var last_sim
var _foot_motion_source:RefCounted
var _foot_route_segments:Dictionary={}
var _road_route_lengths:Dictionary={}
const ROAD_WHEEL_KINDS:=["small_digger","small_truck","loader_dozer","chrome_crusher","small_laser_cutter","large_laser_cutter"]

func _ready():
	visibility_changed.connect(func():
		if not is_visible_in_tree():_clear_discovery_waves())
	_crew_box_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crew_box_overlay)
	_crew_box_overlay.draw.connect(_draw_crew_box)
	get_window().mouse_exited.connect(_cancel_crew_drag)
	get_window().mouse_exited.connect(_clear_construction_hover)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			_clear_construction_hover())
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 38.0
	cam.near = 0.06
	cam.far = 350.0
	cavern_art = CAVERN_ART.new()
	industrial_art = INDUSTRIAL_ART.new()
	crew_art = CREW_ART.new()
	_unknown_material.shader = UNKNOWN_SHADER
	_unknown_material.set_shader_parameter("strata",UNKNOWN_STRATA)
	cam.current = true
	_field_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field_tip.focus_mode = Control.FOCUS_NONE
	_field_tip.add_theme_font_size_override("font_size",12)
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color("#152123ef")
	plate.set_corner_radius_all(3)
	plate.content_margin_left = 6
	plate.content_margin_right = 6
	plate.content_margin_top = 2
	plate.content_margin_bottom = 2
	_field_tip.add_theme_stylebox_override("normal",plate)
	_crew_box_overlay.add_child(_field_tip)
	_field_tip.hide()
	hover = _frame("d8fbff")
	hover.visible = false
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func _material(color: String, glow: bool) -> StandardMaterial3D:
	var key := color + str(glow)
	if not mats.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.84
		if glow:
			mat.emission_enabled = true
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 0.65
		mats[key] = mat
	return mats[key]

func _piece(parent: Node3D, at: Vector3, dims: Vector3, color: String, shape := "box", glow := false) -> MeshInstance3D:
	if not meshes.has(shape):
		if shape == "box":
			meshes[shape] = BoxMesh.new()
		else:
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 12 if shape == "round" or shape == "drill" else 6
			cylinder.rings = 0
			cylinder.height = 1.0
			cylinder.top_radius = 0.02 if shape == "tip" or shape == "drill" else 0.5
			meshes[shape] = cylinder
	var node := MeshInstance3D.new()
	node.mesh = meshes[shape]
	node.material_override = _material(color,glow)
	parent.add_child(node)
	node.position = at
	node.scale = dims
	return node

func _frame(color: String) -> Node3D:
	var marker := Node3D.new()
	add_child(marker)
	for x in [-1,1]:
		for z in [-1,1]:
			_piece(marker,Vector3(x*0.325,0,z*0.443),Vector3(0.25,0.024,0.032),color,"box",true)
			_piece(marker,Vector3(x*0.443,0,z*0.325),Vector3(0.032,0.024,0.25),color,"box",true)
	return marker

func _high(kind) -> bool:
	return kind in ["dirt","wall","hard","hard_rock","solid","solid_rock","crystal","ore"]

func _revealed(sim, c: Vector2i) -> bool:
	return not ("fog_enabled" in sim and sim.fog_enabled) or ("revealed" in sim and bool(sim.revealed.get(c,false)))

func _visible_kind(sim, c: Vector2i) -> String:
	if not sim.cells.has(c): return ""
	return sim.cells[c] if _revealed(sim,c) else "fog"

func _tile_neighbors(sim, c: Vector2i, kind: String) -> int:
	var liquid := kind in ["lava","water"]
	if not liquid and not _high(kind): return 0
	var mask := 0
	for i in range(4):
		var neighbor := _visible_kind(sim,c+ADJACENT[i])
		if (liquid and neighbor == kind) or (not liquid and (_high(neighbor) or neighbor == "fog")):
			mask |= 1 << i
	return mask

func set_frozen_geology(enabled: bool, dark_transition := false) -> void:
	_unknown_material.set_shader_parameter("frozen_transition",dark_transition)
	if _frozen_geology != enabled:
		_frozen_geology = enabled
		last_sim = null

func set_eroded_cap_transition(enabled: bool) -> void:
	_unknown_material.set_shader_parameter("eroded_transition",enabled)

func _apply_frozen_geology(tile: MeshInstance3D,kind: String) -> void:
	if not kind in ["floor","base","rubble","dirt","wall","hard","hard_rock","solid","solid_rock","ore","crystal"]:
		return
	if _frozen_materials.is_empty():
		for layer in 5:
			var material := ShaderMaterial.new()
			material.shader = FROZEN_GEOLOGY
			material.set_shader_parameter("layer",layer)
			material.set_shader_parameter("strata",UNKNOWN_STRATA)
			_frozen_materials.append(material)
	if tile.mesh.get_surface_count()>=1:
		tile.set_surface_override_material(0,_frozen_materials[0])
	# Only the host of a mineral outcrop inherits local frost. The separate
	# ore/crystal surface and the carried/loose models keep their own material.
	if tile.mesh.get_surface_count()>=2:
		var layer:=4 if kind in ["ore","crystal"] else (3 if kind=="wall" else (2 if kind=="rubble" else 1))
		tile.set_surface_override_material(1,_frozen_materials[layer])

func set_volcanic_geology(enabled: bool) -> void:
	if _volcanic_geology != enabled:
		_volcanic_geology = enabled
		last_sim = null

func _apply_volcanic_geology(tile: MeshInstance3D,kind: String) -> void:
	if not kind in ["floor","base","rubble","wall","hard","hard_rock","solid","solid_rock","ore","crystal"]:
		return
	if _volcanic_materials.is_empty():
		for layer in 2:
			var material := ShaderMaterial.new()
			material.shader = VOLCANIC_GEOLOGY
			material.set_shader_parameter("layer",layer)
			material.set_shader_parameter("strata",UNKNOWN_STRATA)
			_volcanic_materials.append(material)
	if tile.mesh.get_surface_count()>=1:
		tile.set_surface_override_material(0,_volcanic_materials[0])
	# Keep already accepted crystal / ore host and deposits intact.
	if kind not in ["ore","crystal"] and tile.mesh.get_surface_count()>=2:
		tile.set_surface_override_material(1,_volcanic_materials[1])

func _tile(c: Vector2i, kind: String, neighbors: int, depth := 0, crystal_units:=0, ore_units:=0, grade:=0):
	_terrain_revision += 1
	if kind in CURRENTS.LIQUIDS or kinds.get(c,"") in CURRENTS.LIQUIDS:
		_liquid_dirty = true
	if terrain.has(c):
		terrain[c].queue_free()
		terrain.erase(c)
	kinds[c] = kind
	topology[c] = neighbors
	if depth > 0:
		_rubble_tiers[c] = depth
	else:
		_rubble_tiers.erase(c)
	# A hidden tile has no node or sampled asset: it belongs to the generic rock cap.
	if kind == "fog": return
	var n := absi(c.x*751 + c.y*2371 + c.x*c.y*29)
	var cut_axis:=Vector2i.ZERO
	if crystal_units in [1,2,3] and last_sim!=null and last_sim.resource_priority.get("graded_hot_seams",false):
		if c==last_sim.NW_SALVAGE_HOST:cut_axis=last_sim.NW_SALVAGE_LANE.back()-c
		elif c==last_sim.LAVA_POCKET_CAP:cut_axis=last_sim.LAVA_POCKET_LANE.back()-c
	var tile: Node3D = cavern_art.tile_with_neighbors(kind,n,neighbors,maxi(depth,1),_frozen_geology and kind == "rubble",crystal_units,ore_units,cut_axis,grade)
	if _frozen_geology and tile is MeshInstance3D:
		_apply_frozen_geology(tile,kind)
	elif _volcanic_geology and tile is MeshInstance3D:
		_apply_volcanic_geology(tile,kind)
	# The continuous earth is a flat receiver, not an occluder. Prevent
	# shallow-angle shadow-map self-interference on both rendering paths.
	# Freestanding rock, rubble, units and buildings keep casting shadows.
	if kind in ["floor","base"] and tile is MeshInstance3D:
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)
	tile.position = Vector3(c.x,0,c.y)
	terrain[c] = tile

const ICE_BACKS := preload("res://game/visual/ice_corner_backs.gd")
var _ice_backs: MeshInstance3D
var _ice_backs_revision := -1

func _sync_ice_backs() -> void:
	if view_mode == "top" or not _frozen_geology or not _terrain_fog_snapshot or _frozen_materials.is_empty():
		if is_instance_valid(_ice_backs): _ice_backs.hide()
		return
	if _ice_backs_revision != _terrain_revision:
		_ice_backs_revision = _terrain_revision
		var backing := ICE_BACKS.make(kinds)
		if backing != null and not is_instance_valid(_ice_backs):
			_ice_backs = MeshInstance3D.new()
			_ice_backs.name = "SurveyedIceCreases"
			_ice_backs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_ice_backs)
		if is_instance_valid(_ice_backs):
			_ice_backs.mesh = backing
			_ice_backs.material_override = _frozen_materials[1]
	if is_instance_valid(_ice_backs): _ice_backs.visible = _ice_backs.mesh != null

# Shared shaders by cliff style and four public edge flags, not by mission
# or hidden cell contents. Refresh only with the surveyed terrain revision.
var _dry_crown_materials: Dictionary = {}
func _sync_dry_crown(c: Vector2i, active: bool) -> void:
	var tile: MeshInstance3D = terrain.get(c)
	if tile == null or tile.mesh.get_surface_count() < 2: return
	var edges := 0
	var sides := Vector4.ZERO
	if active:
		for i in 4:
			if kinds.get(c + ADJACENT[i], "") == "fog":
				edges |= 1 << i
				sides[i] = 1.
	if int(tile.get_meta(&"dry_crown_edges", 0)) == edges: return
	tile.set_meta(&"dry_crown_edges", edges)
	if edges == 0:
		tile.set_surface_override_material(1, null)
		return
	var original: ShaderMaterial = tile.mesh.surface_get_material(1)
	var key := original.get_instance_id() * 16 + edges
	if not _dry_crown_materials.has(key):
		var mat: ShaderMaterial = original.duplicate()
		mat.set_shader_parameter("unseen_sides", sides)
		_dry_crown_materials[key] = mat
	tile.set_surface_override_material(1, _dry_crown_materials[key])

func _sync_unknown_cap() -> void:
	if _unknown_generation == _terrain_revision: return
	_unknown_generation = _terrain_revision
	_sync_ice_backs()
	var exposed := {}
	for c in kinds:
		if kinds[c] != "fog":
			exposed[c] = true
			if not _frozen_geology and not _volcanic_geology and kinds[c] in ["solid","solid_rock"]:
				_sync_dry_crown(c, _terrain_fog_snapshot)
	# A fully surveyed practice board still sits inside a mine. Its inert outer
	# solid backfill belongs to the continuous cap, not to a pile of cut tiles.
	# Retain the playable cliff faces and terrain nodes (including pick bounds).
	var dry_ports := PackedVector2Array()
	var surveyed_crown := not _terrain_fog_snapshot and _closed_solid_boundary()
	if not _terrain_fog_snapshot and not surveyed_crown:
		dry_ports = _dry_boundary_ports()
		surveyed_crown = not dry_ports.is_empty()
	if not _terrain_fog_snapshot:
		var outer := _outer_solid_backfill(exposed) if surveyed_crown else {}
		for c in outer:
			exposed.erase(c)
		for c in terrain:
			if kinds[c] in ["solid","solid_rock"]:
				terrain[c].visible = not outer.has(c)
	var shallows: Dictionary = UNKNOWN_CAP_ART.wet_islands(kinds) if _terrain_fog_snapshot else {}
	var signature := hash([size_cells,exposed,surveyed_crown,dry_ports,shallows])
	if signature == _unknown_signature and is_instance_valid(_unknown_cap): return
	_unknown_signature = signature
	# The mesh reads only revealed coordinates, never the kinds underneath its lid.
	if not is_instance_valid(_unknown_cap):
		_unknown_cap = MeshInstance3D.new()
		_unknown_cap.name = "UnknowableRock"
		_unknown_cap.material_override = _unknown_material
		_unknown_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_unknown_cap)
	_unknown_material.set_shader_parameter("surveyed_crown",surveyed_crown)
	_unknown_cap.mesh = _unknown_art.make(size_cells,exposed,surveyed_crown,dry_ports,shallows)

func _closed_solid_boundary() -> bool:
	# Fully closed boards need no low transition at a dry port.
	for x in size_cells.x:
		if (not kinds.get(Vector2i(x,0),"") in ["solid","solid_rock"]
			or not kinds.get(Vector2i(x,size_cells.y-1),"") in ["solid","solid_rock"]):
			return false
	for z in size_cells.y:
		if (not kinds.get(Vector2i(0,z),"") in ["solid","solid_rock"]
			or not kinds.get(Vector2i(size_cells.x-1,z),"") in ["solid","solid_rock"]):
			return false
	return true

func _dry_boundary_ports() -> PackedVector2Array:
	# Continue only dry surveyed stone. A liquid crossing the border needs
	# an authored shoreline, never a visual-only continuation of usable water.
	var ports := PackedVector2Array()
	for c: Vector2i in kinds:
		if c.x != 0 and c.y != 0 and c.x != size_cells.x-1 and c.y != size_cells.y-1:
			continue
		var kind: String = kinds[c]
		if kind in ["solid","solid_rock"]: continue
		if not kind in ["floor","base","rubble"]: return PackedVector2Array()
		ports.append(Vector2(c))
	return ports

func _outer_solid_backfill(exposed: Dictionary) -> Dictionary:
	var outer := {}
	var frontier: Array[Vector2i] = []
	for c: Vector2i in exposed:
		if (c.x != 0 and c.y != 0 and c.x != size_cells.x-1 and c.y != size_cells.y-1):
			continue
		if _is_solid_backfill(c):
			outer[c] = true
			frontier.append(c)
	var index := 0
	while index < frontier.size():
		var c: Vector2i = frontier[index]
		index += 1
		for side in ADJACENT:
			var next: Vector2i = c + side
			if not outer.has(next) and _is_solid_backfill(next):
				outer[next] = true
				frontier.append(next)
	return outer

func _is_solid_backfill(c: Vector2i) -> bool:
	if not kinds.get(c,"") in ["solid","solid_rock"]:
		return false
	for side in ADJACENT:
		var adjacent: String = kinds.get(c+side,"")
		if not adjacent in ["","solid","solid_rock"]:
			return false
	return true

func announce_discovery(opened: Array[Vector2i], breach: Vector2i) -> void:
	if not opened.is_empty():
		# The owner may notify before render has swapped out the old fog meshes.
		_discovery_pending.append({"cells":opened.duplicate(),"breach":breach})

func set_survey_seam(cell: Vector2i) -> void:
	_survey_seam = cell
	_sync_survey_seam()

func _sync_survey_seam() -> void:
	var cell := _survey_seam
	var eligible: bool = kinds.get(cell,"") in ["dirt","wall","hard","hard_rock","crystal","ore"]
	if not eligible or (last_sim != null and last_sim.queued.has(cell)):
		if is_instance_valid(_survey_marker): _survey_marker.hide()
		return
	if not is_instance_valid(_survey_marker):
		_survey_marker = Node3D.new()
		_survey_marker.name = "SurveySeam"
		add_child(_survey_marker)
		for y in [0.0,0.12]:
			for side in [-1,1]:
				var angle := float(side)*0.63
				var at := Vector3(side*0.062,y,0.0)
				var backing := _piece(_survey_marker,at,Vector3(0.152,0.060,0.044),"68401d")
				backing.rotation.z = angle
				var flash := _piece(_survey_marker,at+Vector3.BACK*0.027,Vector3(0.138,0.034,0.024),"ffd268","box",true)
				flash.rotation.z = angle
	_survey_marker.show()
	_survey_marker.position = Vector3(cell.x,_wall_height(cell)+0.108,cell.y)
	_survey_marker.rotation.y = atan2(cam.global_basis.z.x,cam.global_basis.z.z)

func _sync_discovery() -> void:
	# Chronology follows active simulation time. An opened pause/menu must not
	# make the room finish lighting when no simulation time has passed.
	var now:=_collapse_clock(last_sim)
	for pending in _discovery_pending:
		var eligible := {}
		for cell in pending.cells:
			if kinds.get(cell,"") in DISCOVERY_FLOORS:
				eligible[cell] = true
		if eligible.is_empty(): continue
		var field := SurfaceTool.new()
		field.begin(Mesh.PRIMITIVE_TRIANGLES)
		var breach: Vector2i = pending.breach
		var distance := _discovery_distances(eligible,breach)
		var step_time:=minf(.084,.62/maxf(1.,float(distance.values().max())))
		var timings := {}
		for cell in eligible:
			var edges := Color(0,0,0,0)
			for i in range(4):
				var side: Vector2i = cell+ADJACENT[i]
				if not kinds.get(side,"") in DISCOVERY_FLOORS: edges[i] = 1.0
			for point in [Vector2.ZERO,Vector2(1,0),Vector2(1,1),Vector2(1,1),Vector2(0,1),Vector2.ZERO]:
				var offset: Vector2 = point-Vector2(0.5,0.5)
				var corner: Vector2i = cell+Vector2i(point)
				if not timings.has(corner):
					# Share an arrival time at each world corner; the light travels
					# across tile edges smoothly instead of exposing strips of grid.
					var sum := 0.0
					var count := 0
					for d in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:
						var near: Vector2i = corner+d
						if near == breach or eligible.has(near):
							sum += float(distance.get(near,breach.distance_to(near)))
							count += 1
					timings[corner] = step_time*sum/maxi(1,count)
				field.set_uv(point)
				field.set_uv2(Vector2(timings[corner],0.0))
				field.set_color(edges)
				field.add_vertex(Vector3(cell.x+offset.x,0.026,cell.y+offset.y))
		var tile_light := MeshInstance3D.new()
		tile_light.name = "DiscoverySweep"
		tile_light.mesh = field.commit()
		tile_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = DISCOVERY_SHADER
		tile_light.material_override = mat
		add_child(tile_light)
		var banks := {}
		var faces := {}
		# Ease the very same visible rock faces out of shadow with their
		# floor. Never add, copy or light a mesh from outside the survey.
		for floor_cell:Vector2i in eligible:
			for side in ADJACENT:
				var pos:Vector2i=floor_cell+side
				if faces.has(pos) or not _high(kinds.get(pos,"")) or not terrain.has(pos):continue
				var wall:=terrain[pos] as MeshInstance3D
				if wall==null:continue
				var old_side:=false
				var arrival:=10000
				for d in ADJACENT:
					var neighbor:Vector2i=pos+d
					if not kinds.get(neighbor,"") in DISCOVERY_FLOORS:continue
					if eligible.has(neighbor):arrival=mini(arrival,int(distance.get(neighbor,0)))
					elif neighbor!=breach:old_side=true
				if old_side or arrival==10000:continue
				var group:=clampi(roundi(arrival*step_time/.09),0,7)
				faces[pos]={"node":wall,"group":group}
		# At most eight tiny transient material resources regardless of area.
		if DisplayServer.get_name()!="headless":
			for record in faces.values():
				var wall:MeshInstance3D=record.node
				if wall.material_overlay!=null:continue
				var group:int=record.group
				if not banks.has(group):
					var shade:=ShaderMaterial.new()
					shade.shader=DISCOVERY_ROCK
					shade.set_shader_parameter("arrival",.09*group)
					banks[group]=shade
				wall.material_overlay=banks[group]
		_discovery_waves.append({"node":tile_light,"start":now,"cells":eligible,"faces":faces,"banks":banks})
	_discovery_pending.clear()
	for i in range(_discovery_waves.size()-1,-1,-1):
		var wave: Dictionary = _discovery_waves[i]
		var elapsed := now-float(wave.start)
		var still_known := true
		for cell in wave.cells:
			if not kinds.get(cell,"") in DISCOVERY_FLOORS:
				still_known = false
				break
		if elapsed >= DISCOVERY_LIFETIME or not still_known:
			_release_discovery_rocks(wave)
			wave.node.hide()
			wave.node.queue_free()
			_discovery_waves.remove_at(i)
		else:
			wave.node.material_override.set_shader_parameter("elapsed",elapsed)
			for shade in wave.banks.values():shade.set_shader_parameter("elapsed",elapsed)


func _discovery_distances(eligible: Dictionary, breach: Vector2i) -> Dictionary:
	# Spread along the opened passages rather than through an unseen wall.
	var result := {breach:0}
	var frontier: Array[Vector2i] = [breach]
	var head := 0
	while head < frontier.size():
		var p := frontier[head]
		head += 1
		for dir in ADJACENT:
			var next := p+dir
			if eligible.has(next) and not result.has(next):
				result[next] = result[p]+1
				frontier.append(next)
	return result

func _release_discovery_rocks(wave:Dictionary)->void:
	if wave.banks.is_empty():return
	for record in wave.faces.values():
		var wall=record.node
		if wave.banks.has(record.group) and is_instance_valid(wall) and wall.material_overlay==wave.banks[record.group]:wall.material_overlay=null

func _clear_discovery_waves():
	for wave in _discovery_waves:
		_release_discovery_rocks(wave)
		wave.node.hide()
		wave.node.queue_free()
	_discovery_waves.clear()

func liquid_flow_checkpoint(sim)->Dictionary:
	# Presentation-only metadata: include surveyed liquid cells, never
	# unseen geography. Solve again so a save immediately after a breach
	# has the same headings as the next actual render.
	var visible:Dictionary={}
	for cell in sim.cells:
		if sim.cells[cell] in CURRENTS.LIQUIDS and _revealed(sim,cell):visible[cell]=sim.cells[cell]
	return CURRENTS.solve(visible,_liquid_flow)

func restore_liquid_flow_history(history:Dictionary)->void:
	_pending_liquid_history=history.duplicate(true)

func _industrial_motion_time(sim)->float:
	var elapsed:float=sim.elapsed_active_seconds()
	# Archived slots without elapsed ticks use the existing render-only
	# fallback; normalize to the regular .8 simulation pace.
	return elapsed if elapsed>=0. else _idle_fallback_time*.8

func industrial_motion_checkpoint(sim)->Dictionary:
	# Presentation-only: never store undiscovered machinery or stale power.
	var history:Dictionary={}
	for c in buildings:
		var record:Dictionary=buildings[c]
		var mechanism:Node3D=record.mechanism
		var actual:Dictionary=sim.structures.get(c,{})
		if mechanism==null or not mechanism.has_method("checkpoint") or not _revealed(sim,c):continue
		if actual.get("kind")!=record.kind or actual.get("powered",false)!=record.powered:continue
		mechanism.pose(_industrial_motion_time(sim))
		history[c]=mechanism.checkpoint()
	return history

func restore_industrial_motion_history(history:Dictionary)->void:
	_pending_industrial_history=history.duplicate(true)

func _sync_liquid_flow() -> void:
	if not _liquid_dirty:
		return
	_liquid_dirty = false
	_liquid_flow = CURRENTS.solve(kinds,_liquid_flow)
	for cell in _liquid_flow:
		var tile := terrain.get(cell) as MeshInstance3D
		if tile != null and tile.mesh.get_surface_count() > 0:
			var info: Dictionary = _liquid_flow[cell]
			tile.set_surface_override_material(0,_water_material(topology[cell],info.kind == "lava",info.heading))

func _sync_liquid_clock(sim)->void:
	if _liquid_flow.is_empty():return
	# Active time plus the saved fixed-step remainder stays smooth between
	# physics ticks, but a pause or render-only redraw advances neither.
	var clock:float=sim.elapsed_active_seconds()
	if clock>=0.0:clock+=clampf(float(sim._clock),0.0,sim.STEP)
	else:clock=_idle_fallback_time
	if is_equal_approx(clock,_liquid_clock):return
	_liquid_clock=clock
	for cache in [_water_materials,_lava_materials]:
		for material in cache.values():material.set_shader_parameter("sim_time",clock)
	cavern_art.set_liquid_clock(clock)

func _water_material(neighbors: int, molten: bool, heading: int) -> ShaderMaterial:
	var cache := _lava_materials if molten else _water_materials
	var key := Vector2i(neighbors,heading)
	if not cache.has(key):
		var material := ShaderMaterial.new()
		material.shader = MOLTEN_LAVA_SHADER if molten else WATER_SHADER
		material.set_shader_parameter("sim_time",_liquid_clock)
		material.set_shader_parameter("flow_direction",CURRENTS.direction(heading))
		if molten:
			material.set_shader_parameter("strata",UNKNOWN_STRATA)
			material.set_shader_parameter("raft_data",preload("res://game/visual/lava_rafts.png"))
		else:
			material.set_shader_parameter("wake_ship",_wake_ship)
			material.set_shader_parameter("wake_geometry",_wake_geometry)
			material.set_shader_parameter("wake_strength",_wake_strength)
		material.set_shader_parameter("shore",Vector4(
			0.0 if neighbors & 1 else 1.0, 0.0 if neighbors & 2 else 1.0,
			0.0 if neighbors & 4 else 1.0, 0.0 if neighbors & 8 else 1.0))
		cache[key] = material
	return cache[key]

func _cell_root(c: Vector2i) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(c.x,0,c.y)
	return root

const ROAD_SEAT_SECONDS := .46
var _road_seats: Dictionary = {}

# Only locally observed construction creates a seat animation. Existing map
# roads, restored roads and ordinary power/topology changes remain in place.
func note_road_placed(cell: Vector2i, clock: float) -> void:
	_road_seats[cell] = clock

func _sync_road_seating(sim) -> void:
	if _road_seats.is_empty():
		return
	var now: float = sim.elapsed_active_seconds()
	for cell in _road_seats.keys():
		var elapsed := maxf(0.0,now-float(_road_seats[cell]))
		var entry: Dictionary = roads.get(cell,{})
		if entry.is_empty() or not _revealed(sim,cell):
			_road_seats.erase(cell)
			continue
		var road: Node3D = entry.node
		if elapsed >= ROAD_SEAT_SECONDS or sim.finished or sim.failed:
			road.position.y = 0.0
			road.rotation = Vector3.ZERO
			road.scale = Vector3.ONE
			_road_seats.erase(cell)
			continue
		# A short fall with a restrained final seating movement. Keep the
		# exact final geometry and all electrical game rules simulation-owned.
		var fall := clampf(elapsed/.29,0.0,1.0)
		var settle := clampf((elapsed-.29)/.17,0.0,1.0)
		road.position.y = .20*(1.0-fall*fall) + .014*sin(PI*settle)
		var pitch := .10*(1.0-smoothstep(0.0,1.0,fall))
		road.rotation.x = pitch
		road.rotation.z = -.48*pitch
		var size := lerpf(.94,1.0,smoothstep(0.0,1.0,fall))
		road.scale = Vector3(size,1.0,size)

func _road(c: Vector2i, powered: bool, links: int) -> Node3D:
	var road := _cell_root(c)
	var deck := cavern_art.road(powered,links) as MeshInstance3D
	# The nearly coplanar deck layers still receive object shadows, but must
	# not project aliasing back onto one another.
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	road.add_child(deck)
	return road

func _structure(c: Vector2i, kind: String, on: bool, level: int, facing: Vector2i, oriented := false, geo := false, refinery := false, super_pad := false, workshop := false, full_power:=false) -> Node3D:
	var b := _cell_root(c)
	if kind == "docks":
		b.add_child(_dock_art.dock(on,level))
		if oriented:
			b.add_child(_dock_art.berth_extension(on))
		b.rotation.y = atan2(float(facing.x),float(facing.y))
	elif kind == "energy_fence":
		b.add_child(_fence_art.fence(on))
		b.rotation.y = atan2(float(facing.x),float(facing.y))
	elif kind == "geological_center":
		b.add_child(_geology_art.create(on,geo))
		if geo: b.rotation.y = atan2(float(facing.x),float(facing.y))
	elif kind == "ore_refinery" and refinery:
		var model:Node3D=industrial_art.building("ore_refinery_expanded",on,level)
		model.name="ore_refinery"
		b.add_child(model)
		b.rotation.y=atan2(float(facing.x),float(facing.y))
	elif kind=="power_station" and full_power:
		var model:Node3D=industrial_art.building("power_station_expanded",on,level)
		model.name="power_station"
		b.add_child(model)
		b.rotation.y=atan2(float(facing.x),float(facing.y))
	elif kind=="upgrade_station" and workshop:
		var model:Node3D=industrial_art.building("upgrade_station_expanded",on,level)
		model.name="upgrade_station"
		b.add_child(model)
		b.rotation.y=atan2(float(-facing.y),float(facing.x))
		var hoist:=WorkshopHoist.new()
		b.add_child(hoist)
		hoist.setup()
	elif kind == "mining_laser":
		b.add_child(MiningLaserArt.new().create(level,on))
	elif kind == "super_teleport":
		var pad:=_super_teleport_art.create(on,level,super_pad)
		b.add_child(pad)
		if super_pad:
			b.rotation.y=atan2(float(facing.x),float(facing.y))
			pad.position.x=-.5
	else:
		var model: Node3D = industrial_art.building(kind,on,level)
		# Keep the entire deck inside the tile. Height gets a larger lift to make the
		# machinery stand above the minifigs without blocking neighboring lanes.
		var bounds := _local_mesh_bounds(model,model.transform)
		var x_edge := maxf(absf(bounds.position.x),absf(bounds.end.x))
		var z_edge := maxf(absf(bounds.position.z),absf(bounds.end.z))
		var xy := Vector3(minf(1.15,0.489/maxf(x_edge,0.001)),1.32,minf(1.15,0.489/maxf(z_edge,0.001)))
		model.scale *= xy
		b.add_child(model)
		if kind in ["teleport_pad","support_station"]: b.rotation.y=atan2(float(facing.x),float(facing.y))
	return b

func _vehicle(parent: Node3D, kind: String) -> Node3D:
	var v := Node3D.new()
	parent.add_child(v)
	var model: Node3D
	match kind:
		"chrome_crusher": model = CHROME_CRUSHER_ART.new().create()
		"small_laser_cutter": model = SMALL_CUTTER_ART.new().create()
		"large_laser_cutter": model = LARGE_CUTTER_ART.new().create()
		_: model = crew_art.vehicle(kind)
	_attach_crew_model(v,model)
	var bounds := _local_mesh_bounds(model,model.transform,true)
	v.scale = render_vehicle_scale(kind,bounds)
	if kind=="granite_grinder":
		# The imported stepped cone is nearly axially symmetric at field scale.
		# Three interrupted steel flats rotate with its actual local +Z spindle.
		var spindle:=v.find_child("Bit",true,false) as Node3D
		if spindle!=null:
			for spec in [Vector3(.080,.161,0.2),Vector3(.151,.140,1.9),Vector3(.225,.092,3.8)]:
				var tooth:=_piece(spindle,Vector3(-sin(spec.z)*spec.y,cos(spec.z)*spec.y,spec.x),Vector3(.095,.030,.055),"50616b")
				tooth.rotation.z=spec.z
	if kind == "small_truck":
		_round_truck_wheels(v)
	v.set_meta("pick_bounds",bounds)
	return v

static func render_vehicle_scale(kind: String, bounds: AABB) -> Vector3:
	var desired: Vector3 = VEHICLE_TARGET_SIZE.get(kind,Vector3.ZERO)
	if desired == Vector3.ZERO or not bounds.has_volume():
		return Vector3.ONE
	var widest := maxf(absf(bounds.position.x),absf(bounds.end.x))*2.0
	# Keep the Digger's original size and axle spacing. Its forward cutting
	# assembly is now compact and its hull's bounds no longer determine length.
	var length := 1.5445 if kind == "small_digger" else bounds.size.z
	if kind == "chrome_crusher":
		# Removed the over-long auger, not the production chassis scale.
		return Vector3(.956938,.922352,1.016627)
	return Vector3(minf(desired.x/widest,1.16),desired.y/bounds.size.y,minf(desired.z/length,1.42))

# Small dark spider, rebuilt against the recognisable retail silhouette.
func _spider_ellipsoid(parent:Node3D,at:Vector3,dims:Vector3,color:String)->MeshInstance3D:
	if not meshes.has("spider_sphere"):
		var sphere:=SphereMesh.new()
		sphere.radial_segments=24;sphere.rings=12
		meshes["spider_sphere"]=sphere
	var n:=MeshInstance3D.new();n.mesh=meshes["spider_sphere"];n.material_override=_material(color,false)
	parent.add_child(n);n.position=at;n.scale=dims
	return n

func _spider_rod(parent:Node3D,a:Vector3,b:Vector3,r1:float,r2:float,color:String)->void:
	var rod:=CylinderMesh.new()
	rod.radial_segments=10;rod.rings=0;rod.height=a.distance_to(b);rod.bottom_radius=r1;rod.top_radius=r2
	var node:=MeshInstance3D.new();node.mesh=rod;node.material_override=_material(color,false)
	parent.add_child(node)
	node.position=(a+b)*.5
	node.quaternion=Quaternion(Vector3.UP,a.direction_to(b))

func _spider() -> Node3D:
	var b:=Node3D.new()
	add_child(b)
	_spider_ellipsoid(b,Vector3(0,.089,-.052),Vector3(.158,.103,.188),"2c2926")
	_spider_ellipsoid(b,Vector3(0,.072,.054),Vector3(.115,.083,.114),"373029")
	_spider_ellipsoid(b,Vector3(0,.133,-.067),Vector3(.095,.021,.108),"3d352a")
	for i in 8:
		var side:float=-1. if i<4 else 1.
		var z:float=float(i%4-1)*.040-.020
		var root:=Node3D.new();root.name="Leg%s"%i;b.add_child(root)
		root.position=Vector3(side*.050,.073,z)
		var sweep:float=(float(i%4)-1.5)*.032
		var knee:=Vector3(side*.083,.028,sweep)
		var foot:=Vector3(side*.145,-.057,sweep*1.65)
		_spider_rod(root,Vector3.ZERO,knee,.012,.008,"3f352b")
		_spider_ellipsoid(root,knee,Vector3(.020,.020,.020),"504137")
		_spider_rod(root,knee,foot,.008,.003,"2c2522")
	for x in [-.025,.025]:
		_spider_ellipsoid(b,Vector3(x,.086,.102),Vector3(.015,.014,.015),"a9874e")
	b.scale=Vector3.ONE*.82
	return b

func _sync_spiders(sim):
	var cells: Array = sim.spiders if "spiders" in sim else []
	while arachnids.size() > cells.size():
		var removed:Node3D=arachnids.pop_back();removed.hide();removed.queue_free()
	for i in range(cells.size()):
		if i >= arachnids.size():
			arachnids.append(_spider())
		var spider := arachnids[i]
		var c: Vector2i = cells[i]
		spider.visible = _revealed(sim,c)
		if not spider.visible: continue
		var phase:float = sim.elapsed_active_seconds()*10.0 + i
		spider.position = Vector3(c.x+sin(phase*0.32)*0.12,absf(sin(phase))*0.025,c.y+cos(phase*0.32)*0.12)
		spider.rotation.y = -phase*0.32+PI/2.0
		for j in range(8):
			var leg := spider.get_node("Leg%s" % j) as Node3D
			leg.rotation.y = float(j%4-1)*0.25 + 0.27*sin(phase+j*PI/2.0)

# Presentation-only crowd clearance in Rocky Horror. The original executable
# exposes radius/box collision callbacks, but their exact monster routing is
# not reconstructed here. Preserve every simulation position and meal anchor.
func _rock_clearance_floor(sim, p: Vector2) -> bool:
	# Leave visible room for shoulders and feet; never step into fog or rock.
	for dx in [-.42,0.,.42]:
		for dz in [-.42,0.,.42]:
			var c := Vector2i(roundi(p.x+dx),roundi(p.y+dz))
			if not _revealed(sim,c) or not sim.cells.get(c,"") in ["floor","base","rubble"]:
				return false
			if sim.structures.has(c) and not sim.structures[c].get("kind","") in ["energy_fence","road"]:
				return false
	return true

func _rock_clearance_distance(p: Vector2, placed: Array[Vector2]) -> float:
	var distance := 10.
	for other in placed:
		distance=minf(distance,p.distance_to(other))
	return distance

func _rock_crowd_positions(sim, entries: Array, clock: float) -> Dictionary:
	var order: Array[int]=[]
	for i in entries.size():
		var m: Dictionary=entries[i]
		var point: Vector2=m.get("pos",Vector2(m.cell))
		if m.get("kind")=="rock" and m.get("state")!="gone" and not (m.has("emerge_wall") and (m.get("state")=="warning" or m.has("wall_return_remaining"))) and _revealed(sim,Vector2i(roundi(point.x),roundi(point.y))):
			order.append(i)
	if order.is_empty():return {}
	# Keep the crystal being picked up at its real tile. Other creatures yield
	# around it; never move the mineral, reward, retreat path, or audio event.
	order.sort_custom(func(a,b):
		var ma: Dictionary=entries[a]
		var mb: Dictionary=entries[b]
		var pa:=ma.has("rock_meal_remaining") or ma.has("defense_frozen") or ma.has("road_stamp_remaining")
		var pb:=mb.has("rock_meal_remaining") or mb.has("defense_frozen") or mb.has("road_stamp_remaining")
		return pa if pa!=pb else a<b)
	var placed: Array[Vector2]=[]
	var result: Dictionary={}
	for i in order:
		var m: Dictionary=entries[i]
		var root: Vector2=m.get("pos",Vector2(m.cell))
		var desired:=root
		var distance:=_rock_clearance_distance(root,placed)
		if m.has("road_stamp_remaining"):
			result[i]=root
			placed.append(root)
			continue
		if not (m.has("rock_meal_remaining") or m.has("defense_frozen")) and distance<1.10:
			# Candidate rings are deliberately less than a tile. In a narrow
			# gallery, accept the best legal improvement, not a wall crossing.
			var best_score:=INF
			var previous:=root
			var old: Node3D=_monster_models.get(i)
			if old!=null and old.has_meta("crowd_anchor"):
				var last: Vector2=old.get_meta("crowd_anchor")
				previous=Vector2(old.position.x,old.position.z)+(root-last)
			for ring in range(0,10):
				for j in (1 if ring==0 else 24):
					var angle:=TAU*float(j)/24.
					var p:=root+Vector2(cos(angle),sin(angle))*(float(ring)*.10)
					var gap:=_rock_clearance_distance(p,placed)
					if gap<distance-.0001 or not _rock_clearance_floor(sim,p):continue
					var score:=p.distance_to(root)+.65*p.distance_to(previous)+maxf(0.,1.05-gap)*5.
					if score<best_score:
						best_score=score;desired=p
		# Do not pop from one side of a narrow passage to the other when
		# the best candidate changes. Let shoulders temporarily share space
		# rather than jump through a wall. Real resource contact stays fixed.
		var old: Node3D=_monster_models.get(i)
		if old!=null and old.visible and old.has_meta("crowd_clock"):
			var last: Vector2=old.get_meta("crowd_anchor",root)
			var previous:=Vector2(old.position.x,old.position.z)
			var dt:=clampf(clock-float(old.get_meta("crowd_clock")),0.,.35)
			if animation_paused or m.has("defense_frozen"):
				desired=previous
			elif dt<=.000001:
				desired=previous
			else:
				# Follow the real route first; smoothly adjust only its
				# lateral offset. Thus art never falls an extra tile behind.
				var advected:=root+(previous-last).limit_length(.90)
				var step:=advected.move_toward(desired,dt*2.2)
				# A tight corner can invalidate the previous offset; reduce
				# it toward the authoritative floor tile instead of going
				# through an adjoining wall or revealing new territory.
				for attempt in 5:
					var step_cell:=Vector2i(roundi(step.x),roundi(step.y))
					if _revealed(sim,step_cell) and sim.cells.get(step_cell,"") in ["floor","base","rubble"]:break
					step=step.lerp(root,.5) if attempt<4 else root
				desired=step
		result[i]=desired
		placed.append(desired)
	return result

func _sync_monsters(sim):
	var entries: Array = sim.monsters if "monsters" in sim else []
	for i in _monster_models.keys():
		if i >= entries.size() or entries[i].get("state","gone") == "gone":
			_monster_models[i].queue_free()
			_monster_models.erase(i)
			_fence_contacts.erase(i)
	var now := Time.get_ticks_msec()*0.001
	var sim_clock: float = sim.elapsed_active_seconds()
	if sim_clock < 0.: sim_clock = _idle_fallback_time
	var crowd := _rock_crowd_positions(sim,entries,sim_clock) if sim.classic_rock_meal() else {}
	for i in range(entries.size()):
		var creature: Dictionary = entries[i]
		var state: String = creature.get("state","gone")
		if state == "gone": continue
		var cell: Vector2i = creature.cell
		var den: Vector2i = creature.get("den",Vector2i(-1,-1))
		var kind: String = "rock"
		match creature.get("kind","rock"):
			"ice", "ice_monster": kind = "ice"
			"lava", "lava_monster": kind = "lava"
			"slug", "slimy_slug": kind = "slug"
			"bat", "cave_bat": kind = "bat"
		var smooth: Vector2 = creature.get("pos",Vector2(cell))
		var screen_cell := Vector2i(roundi(smooth.x),roundi(smooth.y))
		var surface := -0.009 if kind != "bat" and kinds.get(screen_cell) == "lava" else 0.0
		var display: Vector2=crowd.get(i,smooth)
		if creature.has("road_stamp_remaining") or _fence_contacts.has(i):display=smooth
		var wall_emerging:bool=creature.has("emerge_wall") and state=="warning"
		var wall_returning:bool=creature.has("wall_return_remaining")
		if wall_emerging or wall_returning:
			var progress:=clampf(1.-float(creature.warning)/sim.ROCK_EMERGE_SECONDS,0.,1.) if wall_emerging else clampf(float(creature.wall_return_remaining)/sim.ROCK_WALL_RETURN_SECONDS,0.,1.)
			var outward:=Vector2(den-Vector2i(creature.emerge_wall))
			display=Vector2(den)-outward*.92*(1.-smoothstep(.20,.93,progress))
		var store_side:=Vector2i.ZERO
		if kind=="rock" and sim.classic_store_strike():
			store_side=_store_strike_side(sim,creature,smooth)
			if store_side!=Vector2i.ZERO:
				# The simulation's contact cell is the building tile. Art
				# plants its feet at the actual outer edge instead of walking
				# through the depot mesh, then rejoins the retreat naturally.
				display=Vector2(sim.base)+Vector2(store_side)*maxf(.82,smooth.distance_to(Vector2(sim.base)))
		var p := Vector3(display.x,surface,display.y)
		var visible := _revealed(sim,screen_cell) and (not (wall_emerging or wall_returning) or _revealed(sim,creature.emerge_wall))
		var model: Node3D = _monster_models.get(i)
		if model != null and (model.get_meta("species") != kind or model.get_meta("den") != den):
			model.hide()
			model.queue_free()
			_monster_models.erase(i)
			model = null
		if model == null:
			if not visible: continue
			var home := den if den != Vector2i(-1,-1) else cell
			var seed_value := absi(hash([home,i]))
			match kind:
				"slug":
					model = _slug_art.slug(seed_value)
				"bat":
					model = _bat_art.flock(seed_value)
				_:
					model = _monster_art.monster(seed_value,kind)
			model.set_meta("species",kind)
			model.set_meta("den",den)
			model.position = p
			if kind == "lava":
				var heat := OmniLight3D.new()
				heat.name = "LavaHeat"
				heat.position = Vector3(0,0.53,0)
				heat.light_color = Color("ff8140")
				heat.light_energy = 0.31
				heat.omni_range = 1.46
				heat.omni_attenuation = 1.35
				model.add_child(heat)
			add_child(model)
			_monster_models[i] = model
		# Gait and heading use authoritative motion, not lateral art clearance.
		var old_anchor: Vector2=model.get_meta("crowd_anchor",smooth)
		var movement := smooth-old_anchor
		if kind!="rock":movement=Vector2(p.x-model.position.x,p.z-model.position.z)
		if animation_paused and model.has_meta("crowd_anchor"):
			p.x=model.position.x;p.z=model.position.z
		model.set_meta("crowd_anchor",smooth)
		model.set_meta("crowd_clock",sim_clock)
		# Water/lava surfaces sit fractionally below floor; keep walking continuous at the rim.
		p.y = lerpf(model.position.y,p.y,0.3)
		model.position = p
		model.visible = visible
		if not visible:
			if kind in ["rock","ice","lava"]:
				model.set_meta("rock_last_clock",sim_clock)
				model.set_meta("elemental_last_state",state)
			continue
		if kind not in ["ice","lava"] and movement.length_squared() > 0.000002:
			model.rotation.y = atan2(-movement.x,-movement.y)
		var pose_state := "idle"
		match state:
			"warning", "attacking": pose_state = "attacking"
			"roaming", "retreating":
				if movement.length_squared() > 0.000002: pose_state = "walking"
			"eating": pose_state = "eating"
		if kind == "slug":
			var drains: Dictionary = sim.slug_drains if "slug_drains" in sim else {}
			if state in ["drain","draining","attacking"] or (state == "retreating" and drains.has(screen_cell)):
				pose_state = "draining"
			elif state in ["roaming","retreating"]:
				# A second render of the same authoritative movement sample
				# must not switch a crawling slug back to its idle pose.
				pose_state = "walking" if state=="retreating" or creature.get("next",Vector2i(-1,-1))!=Vector2i(-1,-1) or Vector2(creature.pos).distance_squared_to(Vector2(creature.cell))>0.000002 else "idle"
			_slug_art.pose(model,sim_clock,pose_state)
		elif kind == "bat":
			var contact_age:=sim_clock-float(_bat_flock_contacts.get(i,-100.))
			var dive:=smoothstep(-.02,.08,contact_age)*(1.-smoothstep(.26,.65,contact_age))
			if contact_age>=.65:_bat_flock_contacts.erase(i)
			_bat_art.pose_flock(model,sim_clock,state,dive)
		else:
			var frozen := float(creature.get("defense_frozen",0.0)) > 0.0
			var ice := model.get_node_or_null("ToyFrost") as Node3D
			if kind in ["rock","ice","lava"]:
				_freeze_shell_art.sync(model,float(creature.get("defense_frozen",0.0)))
				_sync_elemental_pose(model,sim_clock,movement,state,frozen,kind,float(creature.get(str(kind)+"_meal_remaining",0.)))
				if frozen and kind=="rock":
					# Recreate one braced pose and route-facing direction on
					# Continue. No reliance on a transient previous render.
					var target:Vector2i=creature.next
					if target==sim.NONE:
						var route=sim._monster_target_route(creature)
						if route!=null and not route.is_empty():target=route.front()
					if target!=sim.NONE:
						var heading:=Vector2(target)-smooth
						if heading.length_squared()>.00001:model.rotation.y=atan2(-heading.x,-heading.y)
					_monster_art.pose_rock(model,0.,0.,0.,.20)
				if kind=="rock" and not frozen:
					# Face the first real route segment when a preplaced actor wakes.
					if state=="warning" and not model.has_meta("den_heading"):
						var path=sim._monster_target_route(creature)
						if path!=null and not path.is_empty() and _revealed(sim,path.front()):
							var direction:Vector2i=path.front()-cell
							model.rotation.y=atan2(-direction.x,-direction.y)
						model.set_meta("den_heading",true)
					elif state!="warning" and model.has_meta("den_heading"):
						model.remove_meta("den_heading")
					if creature.has("emerge_wall"):
						_sync_wall_emerge_pose(sim,model,creature)
					else:
						_sync_rock_den_pose(model,creature,smooth,den)
					if creature.has("store_strike_remaining") and store_side!=Vector2i.ZERO:
						model.rotation.y=atan2(float(store_side.x),float(store_side.y))
						_monster_art.pose_store_strike(model,1.-float(creature.store_strike_remaining)/.72)
						_sync_store_hit_flecks(model,.30-float(creature.store_strike_remaining))
					else:
						if model.has_meta("store_strike_progress"):model.remove_meta("store_strike_progress")
						_sync_store_hit_flecks(model,-1.)
					# The expedition uses only the authored anticipation part of the
					# existing rock pose, at the exact saved fixed-tick progress.
					# No contact animation is predicted before the simulation hit.
					var windup:Dictionary=sim.GauntletDiggerContact.windup_view(sim) if creature.den==sim.GauntletDiggerContact.DEN else {}
					if not windup.is_empty():
						var toward:Vector2=windup.pos-smooth
						if toward.length_squared()>.002:model.rotation.y=atan2(-toward.x,-toward.y)
						_monster_art.pose_store_strike(model,.26*float(windup.ticks)/sim.GauntletDiggerContact.WINDUP_TICKS)
						model.set_meta("gauntlet_windup_ticks",windup.ticks)
					elif model.has_meta("gauntlet_windup_ticks"):model.remove_meta("gauntlet_windup_ticks")
					if creature.has("road_stamp_remaining"):
						var heading:Vector2i=creature.road_stamp_heading
						model.rotation.y=atan2(-heading.x,-heading.y)
						_monster_art.pose_road_stamp(model,1.-float(creature.road_stamp_remaining)/sim.ROCK_STAMP_SECONDS)
						_sync_road_stamp_fragments(model,creature,sim)
					else:
						if model.has_meta("road_stamp_progress"):model.remove_meta("road_stamp_progress")
						var shattered:=model.get_node_or_null("RoadStampFragments")
						if shattered!=null:shattered.hide();shattered.queue_free()


				if kind=="lava" and not frozen:
					_sync_lava_den_pose(sim,model,creature,smooth,den)
				if kind=="ice":_sync_ice_meal_crystal(model,float(creature.get("ice_meal_remaining",0.)))
				if kind in ["rock","lava"]:
					if creature.has(str(kind)+"_meal_heading"):
						var heading:Vector2i=creature[str(kind)+"_meal_heading"]
						model.rotation.y=atan2(-heading.x,-heading.y)
					_sync_ice_meal_crystal(model,float(creature.get(str(kind)+"_meal_remaining",0.)),"RockMealCrystal" if kind=="rock" else "LavaMealCrystal")
				if creature.has("pusher_recovery") and kind=="rock":
					var recoil:=smoothstep(0.,.10,float(creature.pusher_recovery))
					_monster_art.pose_rock(model,0.,0.,0.,0.)
					var body:Node3D=model.get_node("Body")
					body.rotation.x-=.33*recoil
					for arm in ["ArmL","ArmR"]:body.get_node(arm).rotation.x-=.65*recoil
				_sync_fence_contact(i,model,creature,sim_clock,kind,frozen)
				continue
			if frozen:
				if ice == null:
					ice = _toy_frost(model)
				if not model.has_meta("frozen_pose_clock"):
					model.set_meta("frozen_pose_clock",now)
					model.set_meta("frozen_pose_name",pose_state)
				pose_state = str(model.get_meta("frozen_pose_name"))
			elif model.has_meta("frozen_pose_clock"):
				model.remove_meta("frozen_pose_clock")
				model.remove_meta("frozen_pose_name")
			if ice != null: ice.visible = frozen
			_monster_art.pose(model,float(model.get_meta("frozen_pose_clock",now)),pose_state)

# Metal and stone fragments at the actual pavement failure, not a second
# road or mined stack. Both motion and lifetime follow the saved sim timer.
func _sync_road_stamp_fragments(model:Node3D,creature:Dictionary,sim)->void:
	var fx:=model.get_node_or_null("RoadStampFragments") as Node3D
	var age:float=sim.ROCK_STAMP_CONTACT_AT-float(creature.road_stamp_remaining)
	if not creature.road_stamp_hit or age<0.:
		if fx!=null:fx.hide()
		return
	if fx==null:
		fx=Node3D.new();fx.name="RoadStampFragments";model.add_child(fx)
		var pebble:=BoxMesh.new()
		var deck:=StandardMaterial3D.new();deck.albedo_color=Color("65747a");deck.roughness=.78;deck.metallic=.28
		var rail:=deck.duplicate() as StandardMaterial3D;rail.albedo_color=Color("63929a")
		for i in 12:
			var chip:=MeshInstance3D.new();chip.mesh=pebble;chip.material_override=rail if i%4==0 else deck
			chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i<4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chip.name="Paver%d"%i;fx.add_child(chip)
		var origin:=Vector3(creature.cell.x,.24,creature.cell.y)
		var landing:=Vector3(creature.cell.x,.06,creature.cell.y)
		var dust:=_collapse_art.burst(origin,landing,absi(hash([creature.cell,683])),"dozer","wall")
		dust.name="PavementDust";fx.add_child(dust);dust.top_level=true;dust.global_transform=Transform3D.IDENTITY
	fx.show()
	for i in 12:
		var chip:=fx.get_node("Paver%d"%i) as MeshInstance3D
		var elapsed:=age-.013*float(i%5)
		var t:=clampf(elapsed/(.35+.027*float(i%4)),0.,1.)
		var life:=1.-smoothstep(.59,.98,age)
		var angle:=float(i)*2.39996323
		var speed:=.27+.05*float(i%4)
		var bounce:=maxf(0.,sin(PI*t))*(.22+.045*float(i%3))
		chip.position=Vector3(.13+cos(angle)*(.08+t*speed),.065+bounce,sin(angle)*(.08+t*speed))
		chip.rotation=Vector3(angle+t*6.,t*7.,angle*.8+t*4.)
		chip.scale=Vector3(.19-.015*float(i%4),.045+.01*float(i%3),.12+.025*float(i%4))*life
		chip.visible=elapsed>=0. and life>.01
	var dust:=fx.get_node("PavementDust") as Node3D
	_collapse_art.pose(dust,age*1.65,cam.global_position)

# Small non-resource chips at the real contact, sampled from the strike's
# remaining time. No damage effects during the windup or on a protected store.
func _sync_store_hit_flecks(model:Node3D,age:float)->void:
	var burst:=model.get_node_or_null("StoreHitFlecks") as Node3D
	if age<0. or age>.30:
		if burst!=null:burst.hide()
		return
	if burst==null:
		burst=Node3D.new();burst.name="StoreHitFlecks";model.add_child(burst)
		var pebble:=SphereMesh.new();pebble.radial_segments=6;pebble.rings=3
		var material:=StandardMaterial3D.new();material.albedo_color=Color("a69a80");material.roughness=.92
		for i in 8:
			var chip:=MeshInstance3D.new();chip.mesh=pebble;chip.material_override=material
			chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;burst.add_child(chip)
	burst.show()
	for i in burst.get_child_count():
		var chip:=burst.get_child(i) as Node3D
		var u:float=clampf(age/(.24+.007*float(i)),0.,1.)
		var angle:=float(i)*2.39996323
		chip.position=Vector3(.16+cos(angle)*(.03+.18*u),.39+sin(PI*u)*(.20+.035*float(i%3)),-.49+sin(angle)*(.02+.14*u))
		var size:float=(.04+.012*float(i%3))*(1.-u)
		chip.scale=Vector3(size,size*.72,size)
		chip.visible=size>.004
		chip.rotation=Vector3(angle+u*5.,u*8.,angle*.6)

# Use only the actual final approach/retreat segment, and keep the actor
# outside the depot mesh. This never changes the logical route or hit cell.
func _store_strike_side(sim,creature:Dictionary,point:Vector2)->Vector2i:
	if point.distance_to(Vector2(sim.base))>.82 or sim.structures.get(sim.base,{}).get("kind","")!="tool_store":return Vector2i.ZERO
	if creature.has("store_strike_outward"):return creature.store_strike_outward
	var state:String=creature.get("state","gone")
	var cell:Vector2i=creature.cell
	var next:Vector2i=creature.get("next",Vector2i(-1,-1))
	if state=="roaming" and next==sim.base:return cell-sim.base
	if cell==sim.base and state in ["roaming","retreating"] and not creature.get("repelled",false):
		if next!=Vector2i(-1,-1):return next-sim.base
		var path=sim._route(cell,creature.den,false)
		if path!=null and not path.is_empty():return path.front()-cell
	return Vector2i.ZERO

# The authored M markers are actual floor dens, not retail Emerge map walls.
# Never animate an actor through solid rock or move the real den, or delay play.
# The simulation emits an exact powered-fence contact, never a visual
# guess from a retreating actor crossing another fence. This short-lived
# art uses the active simulation clock and is not replayed on Continue.
func announce_fence_contact(index:int,cell:Vector2i,clock:float)->void:
	_fence_contacts[index]={"cell":cell,"start":clock}

func announce_rock_miner_toss(monster:int,worker:int,origin:Vector2,landing:Vector2i,clock:float)->void:
	_clear_rock_miner_toss(worker)
	_rock_miner_tosses[worker]={"monster":monster,"origin":origin,"landing":landing,"start":clock}

func _clear_rock_miner_toss(worker:int)->void:
	var node:Node3D=_rock_miner_tosses.get(worker,{}).get("landing_fx")
	if is_instance_valid(node):node.hide();node.queue_free()
	_rock_miner_tosses.erase(worker)

func _restore_rock_toss_rigs()->void:
	for node in _rock_toss_restore:
		if is_instance_valid(node):node.transform=_rock_toss_restore[node]
	_rock_toss_restore.clear()

func _sync_rock_miner_tosses(sim)->void:
	for worker in _rock_miner_tosses.keys():
		var e:Dictionary=_rock_miner_tosses[worker]
		var age:float=sim.elapsed_active_seconds()-e.start
		if age<0. or age>=1.02 or worker>=miners.size() or not miners[worker].visible or sim.workers[worker].cell!=e.landing or sim.workers[worker].stun<=0.:
			_clear_rock_miner_toss(worker)
			continue
		if age>=TOSS_LANDING_AT:
			if not e.has("landing_fx"):
				e.landing_fx=_miner_landing_art.create(self,e.landing)
				miner_toss_landed.emit(e.landing)
			_miner_landing_art.pose(e.landing_fx,age-TOSS_LANDING_AT)
		var miner:Node3D=miners[worker]
		var suit:Node3D=miner.get_node("Suit")
		var left:Node3D=suit.get_node("ArmLeft")
		var right:Node3D=suit.get_node("ArmRight")
		for rig in [suit,left,right]:_rock_toss_restore[rig]=rig.transform
		var monster:Node3D=_monster_models.get(e.monster)
		var heading:=Vector2(e.landing)-Vector2(e.origin)
		var t:=smoothstep(.10,TOSS_LANDING_AT,age)
		var airborne:=sin(PI*t)
		var lift:=smoothstep(0.,.10,age)*(1.-smoothstep(.10,.28,age))
		# Offset the rig only; the worker's actual saved position is the safe
		# landing. This avoids moving the logical grid position a second time.
		var sway:=Vector3(-heading.x*(1.-t),.53*airborne+.13*lift,-heading.y*(1.-t))
		miner.rotation.y=atan2(-heading.x,-heading.y)+PI
		# Compute its local offset again after the facing change.
		suit.position=miner.to_local(miner.global_position+sway)
		var tumble:=smoothstep(.10,.49,age)*(1.-smoothstep(.63,1.02,age))
		suit.rotation.x=-1.52*tumble
		suit.rotation.z=.24*airborne
		left.rotation.x=-1.42*(airborne+lift)
		right.rotation.x=-1.62*(airborne+lift)
		if is_instance_valid(monster) and monster.visible and age<.60 and sim.monsters[e.monster].state=="roaming":
			var to_worker:=Vector2(e.origin)-Vector2(monster.position.x,monster.position.z)
			if to_worker.length_squared()>.002:monster.rotation.y=atan2(-to_worker.x,-to_worker.y)
			_monster_art.pose_store_strike(monster,clampf(age/.60+.14,0.,1.))

func announce_freezer_pulse(worker:int,monster:int,clock:float,kind:String="freezer")->void:
	_clear_freezer_pulse(monster)
	_freezer_pulses[monster]={"worker":worker,"start":clock,"node":null,"kind":kind}

func announce_light_guard_pulse(worker:int,monster:int,at:Vector2i,clock:float)->void:
	_clear_freezer_pulse(monster)
	_freezer_pulses[monster]={"worker":worker,"start":clock,"node":null,"kind":"light_guard","at":at}

func _clear_freezer_pulse(index:int)->void:
	var pulse:Dictionary=_freezer_pulses.get(index,{})
	var node:Node3D=pulse.get("node")
	if is_instance_valid(node):node.hide();node.queue_free()
	_freezer_pulses.erase(index)

func _sync_freezer_pulses(sim)->void:
	for index in _freezer_pulses.keys():
		var pulse:Dictionary=_freezer_pulses[index]
		var age:float=sim.elapsed_active_seconds()-pulse.start
		var worker:int=pulse.worker
		var monster:Node3D=_monster_models.get(index)
		var radiant:bool=pulse.kind=="light_guard"
		var target_visible:bool=_revealed(sim,pulse.at) if radiant else is_instance_valid(monster) and monster.visible
		if age<0. or age>=FREEZER_PULSE_ART.DURATION or not target_visible or worker<0 or worker>=miners.size() or not miners[worker].visible or not sim.workers[worker].vehicle.is_empty():
			_clear_freezer_pulse(index)
			continue
		var miner:Node3D=miners[worker]
		var arm:Node3D=miner.get_node("Suit/ArmRight")
		var grip:Node3D=arm.get_node("GripRight")
		var pushing:bool=pulse.kind=="pusher"
		var art:=_light_guard_pulse_art if radiant else _pusher_pulse_art if pushing else _freezer_pulse_art
		var tool:=grip.get_node_or_null("LightGuardTool" if radiant else "PusherTool" if pushing else "FreezerTool") as Node3D
		if tool==null:
			tool=_miner_tools.tool(pulse.kind)
			grip.add_child(tool)
		for other in grip.get_children():
			if other is Node3D and other!=tool and other.name in ["DrillTool","HammerTool","ShovelTool","FreezerTool","PusherTool","LightGuardTool"]:other.hide()
		tool.show()
		var target:=Vector3(pulse.at.x,.55,pulse.at.y) if radiant else to_local(monster.get_node("Body").global_position)+Vector3.UP*.13
		var heading:=target-miner.position
		if Vector2(heading.x,heading.z).length_squared()>.001:
			miner.rotation.y=atan2(-heading.x,-heading.z)
		arm.rotation.x=lerpf(-1.22,-.43,smoothstep(.17,FREEZER_PULSE_ART.DURATION,age))
		if pulse.node==null:
			pulse.node=art.create()
			add_child(pulse.node)
		var origin:=to_local(tool.to_global(Vector3(0,.125,0) if radiant else Vector3(.014,.244,-.006)))
		art.pose(pulse.node,origin,target,age)

func _span_tip(at:Vector2i,other:Vector2i)->Vector3:
	var root:Node3D=buildings[at].node
	var toward:=Vector3(other.x-at.x,0,other.y-at.y).normalized()
	if buildings[at].kind!="energy_fence":return to_local(root.global_position+toward*.35+Vector3.UP*.44)
	var a:=root.to_global(Vector3(-.326,.44,0));var b:=root.to_global(Vector3(.326,.44,0))
	return to_local(b if (b-a).dot(toward)>0 else a)

func _sync_fence_spans(sim)->void:
	var seen:Dictionary={}
	if sim is Object and sim.has_method("fence_gap_endpoints") and sim.resource_priority.has("fence_spans"):
		for at:Vector2i in buildings:
			if buildings[at].kind!="energy_fence" or not buildings[at].powered:continue
			for dir:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var gap:=at+dir;var far:=gap+dir;var axis:=dir.abs()
				if not buildings.has(far) or not _revealed(sim,at) or not _revealed(sim,gap) or not _revealed(sim,far):continue
				var ends:Array=sim.fence_gap_endpoints(gap,axis)
				if ends.is_empty() or ends[0]!=at:continue
				var key:=Vector3i(gap.x,gap.y,axis.x);seen[key]=true
				if not _fence_spans.has(key):
					var node:=_fence_art.field_span(_span_tip(at,far),_span_tip(far,at));add_child(node);_fence_spans[key]=node
	for key in _fence_spans.keys():
		if not seen.has(key):_fence_spans[key].hide();_fence_spans[key].queue_free();_fence_spans.erase(key)

func _sync_fence_contact(index:int,model:Node3D,creature:Dictionary,clock:float,kind:String,frozen:bool)->void:
	var entry:Dictionary=_fence_contacts.get(index,{})
	var age:=clock-float(entry.get("start",-100.))
	var cell:Vector2i=entry.get("cell",Vector2i(-1,-1))
	var fence:Dictionary=buildings.get(cell,{})
	if age>=FENCE_SHOCK_ART.DURATION or age<0. or frozen or creature.state!="retreating" or not creature.repelled or fence.get("kind")!="energy_fence":
		_fence_contacts.erase(index)
		_fence_shock_art.hide_effect(model)
		return
	# A power loss mid-discharge stops the hardware arc; the real retreat
	# has already happened and is never undone or advanced by rendering.
	_monster_art.pose_fence_shock(model,kind,age/FENCE_SHOCK_ART.DURATION)
	_fence_shock_art.show_effect(model,fence.node,age,bool(fence.powered))

func _sync_rock_den_pose(model:Node3D, creature:Dictionary, position_2d:Vector2, den:Vector2i)->void:
	var curl:=0.
	var state:String=creature.get("state","gone")
	if state=="warning":
		curl=smoothstep(0.,1.35,maxf(0.,float(creature.get("warning",0.))))
	elif state=="retreating" and not creature.has("rock_meal_remaining"):
		curl=.95*(1.-smoothstep(.0,.85,position_2d.distance_to(Vector2(den))))
	if curl<=.00001:
		if model.has_meta("den_curl"):model.set_meta("den_curl",0.)
		return
	# On Continue this pose is recreated directly from the saved warning or
	# distance, without triggering another roar or a second countdown.
	_monster_art.pose_den_rock(model,float(model.get_meta("rock_pose_clock",0.)),float(model.get_meta("rock_travel",0.)),float(model.get_meta("rock_amount",0.)),curl)

# This is a true authored wall-trigger actor, distinct from preplaced dens.
# The sim clock drives a cracked surface and real ejected fragments while
# the intact wall still blocks travel and keeps its minerals.
func _sync_wall_emerge_pose(sim,model:Node3D,creature:Dictionary)->void:
	var burst:=model.get_node_or_null("WallEmergenceFragments") as Node3D
	if creature.has("wall_return_remaining"):
		if burst!=null:burst.hide();burst.queue_free()
		var inward:=Vector2(Vector2i(creature.emerge_wall)-Vector2i(creature.den))
		model.rotation.y=atan2(-inward.x,-inward.y)
		_monster_art.pose_wall_emerge(model,clampf(float(creature.wall_return_remaining)/sim.ROCK_WALL_RETURN_SECONDS,0.,1.))
		return
	if creature.state!="warning":
		if burst!=null:burst.hide();burst.queue_free()
		if model.has_meta("wall_emerge_progress"):model.remove_meta("wall_emerge_progress")
		return
	var wall:Vector2i=creature.emerge_wall
	var den:Vector2i=creature.den
	var outward:=Vector2(den-wall)
	var progress:=clampf(1.-float(creature.warning)/sim.ROCK_EMERGE_SECONDS,0.,1.)
	model.rotation.y=atan2(-outward.x,-outward.y)
	_monster_art.pose_wall_emerge(model,progress)
	var age:float=sim.ROCK_EMERGE_RELEASE_AT-float(creature.warning)
	if age<0.:
		if burst!=null:burst.hide()
		return
	if burst==null:
		var origin:=Vector3(wall.x+outward.x*.53,.92,wall.y+outward.y*.53)
		var landing:=Vector3(den.x,.04,den.y)
		burst=_collapse_art.burst(origin,landing,absi(hash([wall,den,37])),"slide",str(kinds.get(wall,"wall")))
		burst.name="WallEmergenceFragments"
		model.add_child(burst);burst.top_level=true;burst.global_transform=Transform3D.IDENTITY
	burst.show()
	_collapse_art.pose(burst,age,cam.global_position)

# Only actual lava cells can submerge an actor. A floor den, eating pose
# or unrelated creature never receives this surface effect.
func _sync_lava_den_pose(sim,model:Node3D,creature:Dictionary,position_2d:Vector2,den:Vector2i)->void:
	var curl:=0.
	var splash_age:=-1.
	var state:String=creature.get("state","gone")
	var liquid:bool=sim.cells.get(den,"")=="lava" and sim.cells.get(Vector2i(roundi(position_2d.x),roundi(position_2d.y)),"")=="lava"
	if state=="sleeping":
		curl=1. # Curled up on dry ground: no molten splash.
	elif not liquid and creature.get("den") in sim.EAST_LAVA_SLEEPERS and sim.resource_priority.get("eastern_lava_chamber",false) and state=="warning":
		curl=smoothstep(0.,sim.EAST_LAVA_RISE_SECONDS,float(creature.warning))
	elif liquid and state=="warning":
		var remaining:=maxf(0.,float(creature.get("warning",0.)))
		curl=smoothstep(0.,1.35,remaining)
		splash_age=1.35-remaining
		if not model.has_meta("lava_den_heading"):
			var path=sim._monster_target_route(creature)
			if path!=null and not path.is_empty() and _revealed(sim,path.front()):
				var direction:Vector2i=path.front()-Vector2i(creature.cell)
				model.rotation.y=atan2(-direction.x,-direction.y)
			model.set_meta("lava_den_heading",true)
	elif liquid and state=="retreating" and not creature.has("lava_meal_remaining"):
		curl=.95*(1.-smoothstep(.0,.75,position_2d.distance_to(Vector2(den))))
	if state!="warning" and model.has_meta("lava_den_heading"):model.remove_meta("lava_den_heading")
	if curl>.00001:
		_monster_art.pose_den_lava(model,float(model.get_meta("rock_pose_clock",0.)),float(model.get_meta("rock_travel",0.)),float(model.get_meta("rock_amount",0.)),curl)
		var heat:=model.get_node("LavaHeat") as OmniLight3D
		heat.light_energy=lerpf(.31,.13,curl)
	elif model.has_meta("lava_den_curl"):model.set_meta("lava_den_curl",0.)
	_sync_lava_den_sparks(model,splash_age)

# A short spray of real-time, bounded molten droplets, not a reticle.
# The active warning countdown drives all motion, including paused/loaded frames.
func _sync_lava_den_sparks(model:Node3D,age:float)->void:
	var spray:=model.get_node_or_null("LavaDenSpray") as Node3D
	if age<.10 or age>1.28:
		if spray!=null:spray.hide()
		return
	if spray==null:
		spray=Node3D.new();spray.name="LavaDenSpray";model.add_child(spray)
		var shape:=SphereMesh.new();shape.radial_segments=7;shape.rings=4
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color("f9a323");material.emission_enabled=true
		material.emission=Color("ff6c14");material.emission_energy_multiplier=1.1
		material.roughness=.65
		for i in 9:
			var drop:=MeshInstance3D.new();drop.mesh=shape;drop.material_override=material
			drop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spray.add_child(drop)
	spray.show()
	for i in spray.get_child_count():
		var drop:=spray.get_child(i) as Node3D
		var u:float=(age-(.12+.071*float(i)))/(.44+.035*float(i%3))
		drop.visible=u>0. and u<1.
		if not drop.visible:continue
		var angle:=float(i)*2.39996323
		var radius:=lerpf(.18,.43,u)
		drop.position=Vector3(cos(angle)*radius,.045+sin(PI*u)*(.16+.075*float(i%3)),sin(angle)*radius)
		var size:float=(.028+.009*float(i%3))*sin(PI*u)
		drop.scale=Vector3(size,size*1.6,size)
		drop.rotation.z=cos(angle)*.6

# Use only the active simulation clock and actual displacement. Repaints,
# paused menus, frozen monsters, and save restoration cannot advance the gait.
func _sync_elemental_pose(model: Node3D,clock: float,movement: Vector2,state: String,frozen: bool,kind: String,meal:float=0.) -> void:
	var previous: float = model.get_meta("rock_last_clock",clock)
	model.set_meta("rock_last_clock",clock)
	var dt := clampf(clock-previous,0.,.25)
	if frozen or animation_paused or dt <= 0.:
		return
	var travel: float = model.get_meta("rock_travel",0.)
	var amount: float = model.get_meta("rock_amount",0.)
	var warning: float = model.get_meta("rock_warning",0.)
	var pose_clock: float = model.get_meta("rock_pose_clock",0.)
	var displacement := movement.length()
	# Ignore a position correction caused by an erosion/restore jump.
	var moving := state in ["roaming","retreating"] and displacement>.00001 and displacement<.55
	if moving:
		travel += displacement
		if kind in ["ice","lava"]:
			var heading := atan2(-movement.x,-movement.y)
			model.rotation.y = lerp_angle(model.rotation.y,heading,1.-exp(-dt*(13. if kind=="ice" else 9.)))
	# Avoid stuttering between discrete simulation steps, then settle naturally.
	var hold: float = model.get_meta("rock_step_hold",0.)
	hold = .14 if moving else maxf(0.,hold-dt)
	amount = lerpf(amount,1. if hold>0. and state in ["roaming","retreating"] else 0.,1.-exp(-dt*9.))
	warning = lerpf(warning,1. if state=="warning" else 0.,1.-exp(-dt*4.5))
	pose_clock += dt
	model.set_meta("rock_step_hold",hold)
	model.set_meta("rock_travel",travel)
	model.set_meta("rock_amount",amount)
	model.set_meta("rock_warning",warning)
	model.set_meta("rock_pose_clock",pose_clock)
	if kind in ["ice","lava"]:
		var last_state: String = model.get_meta("elemental_last_state",state)
		var recoil_key := "ice_recoil" if kind=="ice" else "lava_recoil"
		var recoil: float = model.get_meta(recoil_key,0.)
		# A brief reaction to a real retreat transition, not a new game action.
		if last_state == "roaming" and state == "retreating": recoil = 1.
		else: recoil *= exp(-dt*5.)
		model.set_meta("elemental_last_state",state)
		model.set_meta(recoil_key,recoil)
		if kind=="ice":
			_monster_art.pose_ice(model,pose_clock,travel,amount,warning,recoil,meal)
		else:
			_monster_art.pose_lava(model,pose_clock,travel,amount,warning,recoil,meal)
			var heat := model.get_node("LavaHeat") as OmniLight3D
			heat.light_energy = .31+.055*sin(pose_clock*3.1)+.018*sin(pose_clock*6.7)
	else:
		_monster_art.pose_rock(model,pose_clock,travel,amount,warning,meal)

# This is the visual of the already acquired mineral, not another pile.
func _sync_ice_meal_crystal(model:Node3D,remaining:float,node_name:String="IceMealCrystal")->void:
	var held:=model.get_node_or_null(node_name) as Node3D
	if remaining<=.36:
		if held!=null:
			held.hide();held.queue_free()
		return
	if held==null:
		held=_cargo_model("crystal");held.name=node_name;model.add_child(held)
	var age:=.90-remaining
	var mouth:Node3D=model.get_node("Body/Head/Jaw")
	var end:=model.to_local(mouth.to_global(Vector3(0.,-.02,-.11)))
	var lift:=smoothstep(.08,.44,age)
	held.position=Vector3(0.,.10,-.40).lerp(end,lift)+Vector3(0.,.075*sin(PI*lift),-.19*sin(PI*lift))
	held.rotation.y=age*3.1

func _toy_frost(model: Node3D) -> Node3D:
	var accent := Node3D.new()
	accent.name = "ToyFrost"
	model.add_child(accent)
	for i in 6:
		var angle := float(i) * TAU / 6.0
		var point := Vector3(cos(angle)*0.46,0.12,sin(angle)*0.41)
		var spike := _piece(accent,point,Vector3(0.13,0.37 + 0.08*(i%2),0.14),"8cdaed","tip")
		spike.rotation.z = cos(angle)*0.31
		spike.rotation.x = sin(angle)*0.36
	return accent

func _attach_crew_model(parent: Node3D, model: Node3D):
	parent.add_child(model)
	# An authored rig can have a generic load model; start with its bed empty.
	var placeholder := model.get_node_or_null("Cargo") as Node3D
	if placeholder != null: placeholder.hide()

func _miner() -> Node3D:
	var miner := Node3D.new()
	add_child(miner)
	var body: Node3D = crew_art.miner()
	body.name = "Suit"
	_attach_crew_model(miner,body)
	return miner

func _clear_collapse() -> void:
	for c in _wall_stress.keys(): _remove_wall_stress(c)
	for mark in _collapse_warnings.values(): mark.queue_free()
	_collapse_warnings.clear()
	for burst in _collapse_bursts: burst.node.queue_free()
	_collapse_bursts.clear()
	for warn in _ceiling_warnings.values():
		warn.queue_free()
	_ceiling_warnings.clear()
	for impact in _ceiling_bursts.values():
		impact.node.queue_free()
	_ceiling_bursts.clear()

func announce_ceiling_collapse(cell: Vector2i) -> void:
	if _ceiling_bursts.has(cell):
		return
	var origin := Vector3(cell.x,0.12,cell.y)
	var burst := _ceiling_art.burst(origin, absi(hash([cell,67103])))
	add_child(burst)
	# The impact and warning use the same fixed-step clock as the rockfall.
	_ceiling_bursts[cell] = {"node":burst,"start":_collapse_clock(last_sim)}

func _sync_ceiling(sim) -> void:
	var hazards: Dictionary = sim.ceiling_hazards if "ceiling_hazards" in sim else {}
	var active := {}
	var now := _collapse_clock(sim)
	for cell in hazards:
		var hazard: Dictionary = hazards[cell]
		if not hazard.warning or hazard.done or not _revealed(sim,cell):
			continue
		active[cell] = true
		if not _ceiling_warnings.has(cell):
			var warn := _ceiling_art.warning()
			add_child(warn)
			warn.position = Vector3(cell.x,0.04,cell.y)
			var outline := _frame("ffc67f")
			remove_child(outline)
			warn.add_child(outline)
			outline.scale = Vector3(0.94,1.0,0.94)
			_ceiling_warnings[cell] = warn
		_ceiling_art.pose_warning(_ceiling_warnings[cell],now,float(hazard.remaining))
	for cell in _ceiling_warnings.keys():
		if not active.has(cell):
			_ceiling_warnings[cell].queue_free()
			_ceiling_warnings.erase(cell)
	for cell in _ceiling_bursts.keys():
		var burst: Dictionary = _ceiling_bursts[cell]
		if not _revealed(sim,cell) or not _ceiling_art.pose_burst(burst.node,now-float(burst.start),cam.global_position):
			burst.node.queue_free()
			_ceiling_bursts.erase(cell)

func _collapse_clock(sim) -> float:
	var clock: float = sim.elapsed_active_seconds() if sim != null else -1.
	return clock if clock >= 0. else _idle_fallback_time

func _add_rockfall(sim, cell: Vector2i, old_kind: String, origin_height: float) -> void:
	var mode := "wall" if _high(old_kind) else "slide"
	# One visual for one physical wall, including the M02 special discovery event.
	var now := _collapse_clock(sim)
	if mode == "wall" and _collapse_bursts.any(func(b): return b.cell==cell and b.node.get_meta("motion").mode=="wall" and absf(float(b.start)-now)<.15): return
	var land := Vector3(cell.x,minf(0.42,0.10+int(_rubble_tiers.get(cell,1))*0.075),cell.y)
	var origin := land+Vector3.UP*(maxf(0.62,origin_height) if mode=="wall" else 1.53)
	if mode == "slide" and "collapse_sources" in sim:
		for c in sim.collapse_sources:
			var record: Dictionary = sim.collapse_sources[c]
			if record.get("target") != cell or not _high(kinds.get(c,"")) or not _revealed(sim,c): continue
			var direction := Vector2(cell-c).normalized()
			origin = Vector3(c.x+direction.x*0.52,_wall_height(c)*0.84,c.y+direction.y*0.52)
			break
	var geology := "ice" if _frozen_geology and old_kind not in ["ore","crystal"] else ("lava" if _volcanic_geology else old_kind)
	var burst := _collapse_art.burst(origin,land,absi(hash([cell,sim.elapsed_ticks])),mode,geology)
	add_child(burst)
	_collapse_bursts.append({"node":burst,"start":now,"cell":cell})

func announce_dozer_settle(sim,cell:Vector2i)->void:
	if not _revealed(sim,cell):return
	var landing:=Vector3(cell.x,.05,cell.y)
	var origin:=landing+Vector3.UP*.15
	var geo:="ice" if _frozen_geology else "lava" if _volcanic_geology else "wall"
	var burst:=_collapse_art.burst(origin,landing,absi(hash([cell,sim.elapsed_ticks,"dozer"])), "dozer",geo)
	burst.name="DozerDustAndStone"
	add_child(burst)
	_collapse_bursts.append({"node":burst,"start":_collapse_clock(sim),"cell":cell})

func announce_breakthrough(sim, cell: Vector2i) -> void:
	# M02 discovery precedes the render. The terrain pass will deduplicate it.
	var old_kind: String = kinds.get(cell, "")
	if _high(old_kind) and _revealed(sim,cell):
		_add_rockfall(sim,cell,old_kind,_wall_height(cell))

func announce_seam_material(seam: Vector2i, floor_cell: Vector2i, material:="ore") -> void:
	var direction := Vector2(floor_cell-seam).normalized()
	var source := Vector3(seam.x + direction.x*0.52,0.82,seam.y + direction.y*0.52)
	var landing := Vector3(floor_cell.x,0.10,floor_cell.y)
	var now := _collapse_clock(last_sim)
	var burst := _collapse_art.burst(source,landing,absi(hash([seam,floor_cell,now])),"seam","crystal" if material=="crystal" else "wall")
	burst.name = "CrystalSeamMaterialChips" if material=="crystal" else "SeamMaterialChips"
	if material=="crystal":burst.set_meta("staged_crystal_yield",true)
	add_child(burst)
	_collapse_bursts.append({"node":burst,"start":now,"cell":floor_cell})

func _remove_wall_stress(c: Vector2i) -> void:
	var old: Dictionary = _wall_stress[c]
	if is_instance_valid(old.tile) and old.tile.material_overlay==old.mat:
		old.tile.material_overlay=null
	if is_instance_valid(old.grit):
		old.grit.hide()
		old.grit.queue_free()
	_wall_stress.erase(c)

func _sync_wall_stress(sim) -> void:
	var live := {}
	for i in sim.workers.size():
		var w:Dictionary=sim.workers[i]
		if w.state!="digging" or not w.path.is_empty() or float(w.get("stun",0.))>0.: continue
		var c: Vector2i=w.target
		if not _revealed(sim,c) or not _high(kinds.get(c,"")) or not _revealed(sim,w.cell): continue
		var strength := smoothstep(.29,.98,maxf(float(w.progress),float(sim.assisted_drill_work.get(c,0.))))
		if strength<=.012: continue
		var delta := Vector2(w.cell-c)
		var dir := Vector3(signf(delta.x),0,0) if absf(delta.x)>absf(delta.y) else Vector3(0,0,signf(delta.y))
		if dir==Vector3.ZERO: continue
		var active:bool=not _selected_driller_is_held(sim,i)
		# Retain the already-earned static crack. Only flying wall grit stops
		# when this is the sole held worker; another drill or hazard owns it.
		if not live.has(c) or strength>float(live[c].stress):
			live[c]={"stress":strength,"dir":dir,"active":active or live.get(c,{}).get("active",false)}
		elif active:live[c]["active"]=true
	for c in sim.collapse_sources:
		var record: Dictionary=sim.collapse_sources[c]
		if not record.warning or not _high(kinds.get(c,"")) or not _revealed(sim,c): continue
		var delta:=Vector2(record.target-c)
		var dir:=Vector3(signf(delta.x),0,0) if absf(delta.x)>absf(delta.y) else Vector3(0,0,signf(delta.y))
		if dir==Vector3.ZERO: continue
		live[c]={"stress":.24+.76*(1.-clampf(float(record.remaining),0.,1.)),"dir":dir}
	for actor in sim.monsters:
		if not actor.has("emerge_wall") or actor.state!="warning":continue
		var c:Vector2i=actor.emerge_wall
		if not _revealed(sim,c) or not _revealed(sim,actor.den) or not _high(kinds.get(c,"")):continue
		var delta:Vector2i=actor.den-c
		var age:=1.-clampf(float(actor.warning)/sim.ROCK_EMERGE_SECONDS,0.,1.)
		var stress:=smoothstep(.02,.45,age)*(1.-smoothstep(.75,1.,age))
		if stress>.012:
			if not live.has(c) or stress>float(live[c].stress):
				live[c]={"stress":stress,"dir":Vector3(delta.x,0.,delta.y)}
			else:live[c]["active"]=true
	for c in _wall_stress.keys():
		if not live.has(c) or terrain.get(c)!=_wall_stress[c].tile: _remove_wall_stress(c)
	var clock := _collapse_clock(sim)
	for c in live:
		var tile := terrain.get(c) as MeshInstance3D
		if tile==null:continue
		if not _wall_stress.has(c):
			var mat := ShaderMaterial.new()
			mat.shader=WALL_STRESS_SHADER
			mat.set_shader_parameter("phase_seed",float(absi(hash(c))%100)*.13)
			var kind: String=kinds[c]
			var geo := "ice" if _frozen_geology and kind not in ["ore","crystal"] else ("lava" if _volcanic_geology else kind)
			var grit := _collapse_art.warning(geo)
			add_child(grit)
			tile.material_overlay=mat
			_wall_stress[c]={"tile":tile,"mat":mat,"grit":grit}
		var current: Dictionary=_wall_stress[c]
		current.mat.set_shader_parameter("stress",live[c].stress)
		current.mat.set_shader_parameter("outward",live[c].dir)
		if live[c].get("active",true):
			current.grit.show()
			_collapse_art.pose_warning(current.grit,c,live[c].dir,_wall_height(c),live[c].stress,clock)
		else:current.grit.hide()

func _sync_collapse(sim) -> void:
	_sync_wall_stress(sim)
	var sources: Dictionary = sim.collapse_sources if "collapse_sources" in sim else {}
	for c in _collapse_warnings.keys():
		if not sources.has(c) or not sources[c].get("warning",false) or not _high(kinds.get(c,"")):
			_collapse_warnings[c].hide()
			_collapse_warnings[c].queue_free()
			_collapse_warnings.erase(c)
	var now := _collapse_clock(sim)
	for c in sources:
		var record: Dictionary = sources[c]
		if not record.get("warning",false) or not _high(kinds.get(c,"")): continue
		if not _collapse_warnings.has(c):
			var warn := Node3D.new()
			warn.name = "RockfallWarning"
			add_child(warn)
			var chip := _piece(warn,Vector3.ZERO,Vector3(0.215,0.215,0.033),"9a6028")
			chip.rotation.z = PI*0.25
			var glow := _piece(warn,Vector3(0.0,0.0,0.026),Vector3(0.174,0.174,0.033),"ffbf65","box",true)
			glow.rotation.z = PI*0.25
			_piece(warn,Vector3(0,0.024,0.052),Vector3(0.031,0.091,0.027),"34271c")
			_piece(warn,Vector3(0,-0.056,0.052),Vector3(0.031,0.029,0.027),"34271c")
			var landing := _frame("ffab65")
			remove_child(landing)
			warn.add_child(landing)
			landing.name = "RockfallRunout"
			landing.top_level = true
			# The hazard tile is already surveyed; the marker must not vanish
			# behind its own source wall at the default isometric angle.
			var tint := StandardMaterial3D.new()
			tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tint.no_depth_test = true
			tint.albedo_color = Color("#ffad66dc")
			for corner in landing.get_children():
				corner.material_override = tint
				corner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				# Keep the entire footprint a tile wide, but read at overview.
				var bar: MeshInstance3D = corner
				if bar.scale.x < bar.scale.z:
					bar.scale.x *= 1.65
				else:
					bar.scale.z *= 1.65
			_collapse_warnings[c] = warn
		var mark: Node3D = _collapse_warnings[c]
		var pulse: float = sin(now*6.4+c.x*0.16)*0.09
		mark.scale = Vector3.ONE*(1.0+pulse)
		mark.position = Vector3(c.x,_wall_height(c)+0.30,c.y)
		mark.rotation.y = atan2(cam.global_basis.z.x,cam.global_basis.z.z)
		var target: Vector2i = record.target
		var landing := mark.get_node("RockfallRunout") as Node3D
		landing.visible = _surveys_rockfall_landing(sim, target)
		if landing.visible:
			landing.position = Vector3(target.x,0.042+0.07*int(_rubble_tiers.get(target,0)),target.y)
		landing.scale = Vector3.ONE*0.95
	for i in range(_collapse_bursts.size()-1,-1,-1):
		var burst: Dictionary = _collapse_bursts[i]
		var elapsed := now-float(burst.start)
		if elapsed >= COLLAPSE_FX.LIFETIME or not _revealed(sim,burst.cell):
			burst.node.queue_free()
			_collapse_bursts.remove_at(i)
		else:
			_collapse_art.pose(burst.node,elapsed,cam.global_position)

func _sync_erosion(sim):
	var cracks: Dictionary = sim.erosion_cracks if "erosion_cracks" in sim else {}
	for c in _erosion_marks.keys():
		if not cracks.has(c) or not _revealed(sim,c) or kinds.get(c) == "lava":
			var deck: MeshInstance3D = _erosion_road_mesh(c)
			if deck != null: deck.set_surface_override_material(0,null)
			_erosion_marks[c].queue_free()
			_erosion_marks.erase(c)
	for c in cracks:
		if not _revealed(sim,c) or kinds.get(c) == "lava": continue
		var mark: MeshInstance3D = _erosion_marks.get(c)
		if mark == null:
			_erosion_plane.size = Vector2(0.997,0.997)
			mark = MeshInstance3D.new()
			mark.mesh = _erosion_plane
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			mat.shader = EROSION_SHADER
			mark.material_override = mat
			add_child(mark)
			mark.position = Vector3(c.x,0.012,c.y)
			_erosion_marks[c] = mark
		var heat := Vector4.ZERO
		for i in range(4):
			if kinds.get(c + ADJACENT[i]) == "lava":
				heat[i] = 1.0
		var material := mark.material_override as ShaderMaterial
		material.set_shader_parameter("hot_edges",heat)
		var ratio := clampf(float(cracks[c]),0.0,1.0)
		material.set_shader_parameter("progress",ratio)
		material.set_shader_parameter("erosion_clock",_collapse_clock(sim))
		var deck := _erosion_road_mesh(c)
		if deck == null: continue
		var hot_metal := deck.get_surface_override_material(0) as ShaderMaterial
		if hot_metal == null:
			var ordinary := deck.mesh.surface_get_material(0) as ShaderMaterial
			if ordinary == null: continue
			hot_metal = ordinary.duplicate() as ShaderMaterial
			deck.set_surface_override_material(0,hot_metal)
		hot_metal.set_shader_parameter("thermal_stress",ratio)
		hot_metal.set_shader_parameter("thermal_edges",heat)

func _erosion_road_mesh(cell:Vector2i)->MeshInstance3D:
	var record: Dictionary = roads.get(cell,{})
	if record.is_empty(): return null
	return record.node.get_child(0) as MeshInstance3D

func _sync_reinforcement(sim):
	var armored: Dictionary = sim.reinforced_walls if "reinforced_walls" in sim else {}
	for c in _wall_armor.keys():
		if not armored.get(c,false) or not _high(kinds.get(c,"")):
			_wall_armor[c].node.hide()
			_wall_armor[c].node.queue_free()
			_wall_armor.erase(c)
	for c in armored:
		if not armored[c] or not _high(kinds.get(c,"")): continue
		var tile: Node3D = terrain[c]
		var openings := 0
		for i in range(4):
			if kinds.get(c+ADJACENT[i]) in ["floor","base","rubble","water","lava"]:
				openings |= 1 << i
		var entry: Dictionary = _wall_armor.get(c,{})
		if entry.get("tile") == tile and entry.get("faces") == openings: continue
		if not entry.is_empty():
			entry.node.hide()
			entry.node.queue_free()
		var mount := Node3D.new()
		mount.name = "WallReinforcement"
		# Inherit the wall's local cutaway instead of leaving floating braces.
		tile.add_child(mount)
		var height := float(tile.get_meta("pick_height",0.86))
		for i in range(4):
			if not openings & (1 << i): continue
			var direction: Vector2i = ADJACENT[i]
			var wing := _brace_art.face(height)
			mount.add_child(wing)
			wing.position = Vector3(direction.x*0.55,0,direction.y*0.55)
			wing.rotation.y = atan2(float(direction.x),float(direction.y))
		_wall_armor[c] = {"node":mount,"faces":openings,"tile":tile}

	var jobs := {}
	for c in sim.pending_wall_braces():
		if _high(kinds.get(c,"")) and _revealed(sim,c):jobs[c]=true
	for worker in sim.workers:
		if worker.get("state","") == "reinforcing":
			var c: Vector2i = worker.get("target",Vector2i(-1,-1))
			if _high(kinds.get(c,"")) and not armored.get(c,false): jobs[c] = true
	for c in _reinforcing_marks.keys():
		if not jobs.has(c):
			_reinforcing_marks[c].queue_free()
			_reinforcing_marks.erase(c)
	for c in jobs:
		if not _reinforcing_marks.has(c):
			var mark := _frame("ffd774")
			var bar := _piece(mark,Vector3(0,0.10,0),Vector3(0.29,0.043,0.07),"ffd774","box",true)
			bar.rotation.y = -0.75
			_reinforcing_marks[c] = mark
		_reinforcing_marks[c].position = Vector3(c.x,_marker_height(c),c.y)

	# The overhead work marker covers approach. Only an arrived, actually
	# working miner installs the exposed Y pillar. Partial braces confer no
	# protection and remain cosmetic until sim.reinforced_walls is set.
	var installing := {}
	for worker in sim.workers:
		if worker.state!="reinforcing" or not worker.path.is_empty() or float(worker.get("stun",0.))>0.:continue
		var c:Vector2i=worker.target
		if not jobs.has(c) or not _revealed(sim,c) or float(worker.progress)<=.0: continue
		var delta:=Vector2(worker.cell-c)
		var dir:=Vector2i(signi(int(delta.x)),0) if absf(delta.x)>absf(delta.y) else Vector2i(0,signi(int(delta.y)))
		if dir==Vector2i.ZERO or kinds.get(c+dir, "") not in ["floor","base","rubble"]:continue
		installing[c]={"dir":dir,"progress":float(worker.progress)}
	for c in _brace_installations.keys():
		var entry:Dictionary=_brace_installations[c]
		if not installing.has(c) or terrain.get(c)!=entry.tile or installing[c].dir!=entry.dir:_remove_brace_installation(c)
	for c in installing:
		var tile:=terrain.get(c) as Node3D
		if tile==null:continue
		var dir:Vector2i=installing[c].dir
		if not _brace_installations.has(c):
			var model:=_brace_art.face(float(tile.get_meta("pick_height",.86)))
			model.name="BraceDuringInstallation"
			tile.add_child(model)
			model.position=Vector3(dir.x*.55,0,dir.y*.55)
			model.rotation.y=atan2(float(dir.x),float(dir.y))
			_brace_installations[c]={"node":model,"tile":tile,"dir":dir}
		_brace_art.pose(_brace_installations[c].node,float(installing[c].progress))

func _remove_brace_installation(c:Vector2i)->void:
	var entry:Dictionary=_brace_installations[c]
	if is_instance_valid(entry.node):
		entry.node.hide()
		entry.node.queue_free()
	_brace_installations.erase(c)

func _sync_reinforcement_warning(sim):
	var cell: Vector2i = sim._landslide_source if "_landslide_source" in sim else Vector2i(-1,-1)
	var fired: bool = "_landslide_fired" in sim and sim._landslide_fired
	var live_source: bool = "collapse_sources" in sim and sim.collapse_sources.has(cell)
	if fired or live_source or not _high(kinds.get(cell,"")) or _wall_armor.has(cell):
		if is_instance_valid(_reinforcement_warning): _reinforcement_warning.hide()
		return
	if not is_instance_valid(_reinforcement_warning):
		_reinforcement_warning = Node3D.new()
		_reinforcement_warning.name = "UnstableWallWarning"
		add_child(_reinforcement_warning)
		var shield := _piece(_reinforcement_warning,Vector3.ZERO,Vector3(0.223,0.223,0.033),"75441a")
		shield.rotation.z = PI*0.25
		var field := _piece(_reinforcement_warning,Vector3(0,0,0.023),Vector3(0.178,0.178,0.027),"ffad38","box",true)
		field.rotation.z = PI*0.25
		_piece(_reinforcement_warning,Vector3(0,0.031,0.043),Vector3(0.033,0.086,0.021),"332611")
		_piece(_reinforcement_warning,Vector3(0,-0.047,0.043),Vector3(0.033,0.029,0.021),"332611")
	_reinforcement_warning.position = Vector3(cell.x,_wall_height(cell)+0.26,cell.y)
	_reinforcement_warning.rotation.y = atan2(cam.global_basis.z.x,cam.global_basis.z.z)
	_reinforcement_warning.show()

# Road shape needs only the actual revealed terrain revision, powered road
# dictionary and oriented building records. On touch platforms retain these
# exact snapshots, so static links do not get rebuilt/re-evaluated at the
# render cadence. Building animation, damage, resource intake and selection
# still update on every original frame. No sim state or visuals are removed.
var _touch_road_revision:=-1
var _touch_road_paths:Dictionary={}
var _touch_road_structures:Dictionary={}
var _touch_base_revision:=-1
var _touch_base_cells:Array[Vector2i]=[]
var touch_road_geometry_passes:=0
var _touch_road_cache_enabled:=not ("--touch-test" in OS.get_cmdline_user_args() and "--no-touch-road-cache" in OS.get_cmdline_user_args())

func _sync_road_geometry(sim,paths:Dictionary,structures:Dictionary)->void:
	if touch_enabled and _touch_road_cache_enabled:
		if _touch_road_revision==_terrain_revision and paths==_touch_road_paths and structures==_touch_road_structures:return
		_touch_road_revision=_terrain_revision
		_touch_road_paths=paths.duplicate()
		_touch_road_structures=structures.duplicate(true)
		touch_road_geometry_passes+=1
	var apron_owners: Dictionary = sim.geology_apron_owners(structures,{})
	for c in roads.keys():
		if not paths.has(c) or not _revealed(sim,c) or kinds.get(c) == "lava":
			roads[c].node.queue_free()
			roads.erase(c)
	for c in paths:
		if not _revealed(sim,c) or kinds.get(c) == "lava": continue
		var powered := bool(paths[c])
		var links := 0
		for i in range(4):
			var dir := ADJACENT[i]
			var dock_heading:Vector2i=structures.get(c+dir,{}).get("dock_facing",Vector2i.ZERO)
			if dock_heading!=Vector2i.ZERO and c!=c+dir-dock_heading:continue
			var pad_heading:Vector2i=structures.get(c+dir,{}).get("pad_facing",structures.get(c+dir,{}).get("support_facing",Vector2i.ZERO))
			if pad_heading!=Vector2i.ZERO and c!=c+dir+pad_heading: continue
			var ref_heading:Vector2i=structures.get(c+dir,{}).get("refinery_facing",Vector2i.ZERO)
			if ref_heading!=Vector2i.ZERO and c!=c+dir+ref_heading: continue
			var owner:Vector2i=apron_owners.get(c+dir,c+dir)
			var full_heading:Vector2i=structures.get(owner,{}).get("full_power_facing",Vector2i.ZERO)
			if full_heading!=Vector2i.ZERO and c!=owner+full_heading: continue
			var shop_heading:Vector2i=structures.get(owner,{}).get("workshop_facing",Vector2i.ZERO)
			if shop_heading!=Vector2i.ZERO and c!=owner+shop_heading: continue
			var portal_heading:Vector2i=structures.get(owner,{}).get("super_facing",Vector2i.ZERO)
			if portal_heading!=Vector2i.ZERO and c not in [owner+portal_heading,owner+portal_heading+sim.super_side(portal_heading)]: continue
			if _revealed(sim,c + dir) and kinds.get(c + dir) != "lava" and (paths.has(c + dir) or structures.has(c + dir) or apron_owners.has(c+dir) or kinds.get(c + dir) == "base"):
				links |= 1 << i
		var previous: Dictionary = roads.get(c,{})
		if previous.get("powered") != powered or previous.get("links") != links:
			if not previous.is_empty(): previous.node.queue_free()
			roads[c] = {"node":_road(c,powered,links),"powered":powered,"links":links}

func _sync_infrastructure(sim):
	var paths: Dictionary = sim.get("roads") if "roads" in sim else {}
	var structures: Dictionary = sim.get("structures") if "structures" in sim else {}
	_sync_road_geometry(sim,paths,structures)
	for c in buildings.keys():
		if not _revealed(sim,c) or (not structures.has(c) and kinds.get(c) != "base"):
			buildings[c].node.queue_free()
			buildings.erase(c)
	for c in structures:
		if not _revealed(sim,c): continue
		var data: Dictionary = structures[c]
		_sync_building(c,data.kind,bool(data.get("powered",false)),int(data.get("level",1)))
	_sync_experimental_plant_sites(sim)
	_sync_full_power_sites(sim)
	_sync_geo_sites(sim)
	_sync_refinery_sites(sim)
	_sync_super_sites(sim)
	_sync_damage_markers(sim, structures)
	_sync_refinery_glows(sim, structures)
	if touch_enabled and _touch_road_cache_enabled:
		if _touch_base_revision!=_terrain_revision:
			_touch_base_revision=_terrain_revision
			_touch_base_cells.clear()
			for c in kinds:
				if kinds[c]=="base":_touch_base_cells.append(c)
		for c in _touch_base_cells:
			if not structures.has(c):_sync_building(c,"tool_store",true)
	else:
		for c in kinds:
			if kinds[c] == "base" and not structures.has(c):
				_sync_building(c,"tool_store",true)

# Several carriers may legally use the same task tile. Only their rendered
# feet spread to distinct places on the site; no path or simulation changes.
func _sync_construction_spots(sim)->Dictionary:
	var incoming:Dictionary={}
	for i in sim.workers.size():
		var w:Dictionary=sim.workers[i]
		var target:Vector2i=w.get("supply_site",Vector2i(-1,-1))
		# An already finished carrier can still be standing at the active
		# foundation on Continue. Rebuild its physical slot alongside current
		# deliveries, not at the centre of their ring. No pose is saved or
		# invented for a worker who is elsewhere in the logical mission.
		if w.vehicle.is_empty() and not sim.construction_sites.has(target) and w.state=="idle" and sim.construction_sites.has(w.cell) and Vector2(w.pos).distance_to(Vector2(w.cell))<.10:
			target=w.cell
		if w.vehicle.is_empty() and sim.construction_sites.has(target) and _revealed(sim,target):
			if not incoming.has(target):incoming[target]=[]
			incoming[target].append(i)
	for cell in _construction_spots.keys():
		var occupied:Dictionary=_construction_spots[cell]
		var arriving:Array=incoming.get(cell,[])
		for i in occupied.keys():
			if i>=sim.workers.size():
				occupied.erase(i)
				continue
			var w:Dictionary=sim.workers[i]
			if not _revealed(sim,cell) or not w.vehicle.is_empty() or w.state=="evacuated" or (not arriving.has(i) and Vector2(w.pos).distance_to(Vector2(cell))>.73):
				occupied.erase(i)
		if occupied.is_empty() and arriving.size()<2:_construction_spots.erase(cell)
	for cell in incoming:
		var arriving:Array=incoming[cell]
		if arriving.size()<2 and not _construction_spots.has(cell):continue
		if not _construction_spots.has(cell):_construction_spots[cell]={}
		var occupied:Dictionary=_construction_spots[cell]
		for i in arriving:
			if occupied.has(i):continue
			for slot in CONSTRUCTION_SPOT_ORDER:
				if slot not in occupied.values():
					occupied[i]=slot
					break
	var positions:Dictionary={}
	for cell in _construction_spots:
		var occupied:Dictionary=_construction_spots[cell]
		var compass:=Vector2(sim.base-cell).angle()
		for i in occupied:
			var w:Dictionary=sim.workers[i]
			var distance:=Vector2(w.pos).distance_to(Vector2(cell))
			var amount:=1.-smoothstep(.10,.73,distance)
			if amount<=0.:continue
			var slot:int=occupied[i]
			var radial:=Vector2.from_angle(compass+TAU*float(slot%6)/6.)
			var shift:=Vector3.ZERO if slot==6 else Vector3(radial.x,0,radial.y)*CONSTRUCTION_SPOT_RADIUS*amount
			positions[i]={"shift":shift,"facing":atan2(-radial.x,-radial.y),"cell":cell,"amount":amount}
	return positions

# At the final material set-down, crews step beyond the building's physical
# outline before its first module arrives. Keep gameplay coordinates/dispatch intact.
func _can_assemble_small_site(site:Dictionary)->bool:
	return site.get("kind") in ["teleport_pad","support_station"] or (site.get("kind")=="power_station" and not site.has("full_power_facing") and not site.has("plant_facing"))

func _sync_assembly_clearance(sim,clock:float)->Dictionary:
	for i in _assembly_clearance.keys():
		var entry:Dictionary=_assembly_clearance[i]
		var w:Dictionary=sim.workers[i] if i<sim.workers.size() else {}
		if w.is_empty() or not w.vehicle.is_empty() or w.state=="evacuated" or Vector2(w.pos).distance_to(Vector2(entry.cell))>.70 or not _revealed(sim,entry.cell) or (not sim.construction_sites.has(entry.cell) and not sim.structures.get(entry.cell,{}).get("kind","") in ["teleport_pad","power_station","support_station"]):
			_assembly_clearance.erase(i)
	for cell in sim.construction_sites:
		var site:Dictionary=sim.construction_sites[cell]
		if not _can_assemble_small_site(site) or int(site.total)-int(site.delivered)>2 or not _revealed(sim,cell):continue
		var exits:Array[Vector2i]=[]
		for dir in ADJACENT:
			var exit:Vector2i=cell+dir
			if _revealed(sim,exit) and sim.cells.get(exit,"") in ["floor","rubble","base"] and not sim.structures.has(exit) and not sim.construction_sites.has(exit):
				exits.append(dir)
		if exits.is_empty():continue
		exits.sort_custom(func(a,b):return Vector2i(cell+a).distance_squared_to(sim.base)<Vector2i(cell+b).distance_squared_to(sim.base))
		var occupied:=0
		for entry in _assembly_clearance.values():
			if entry.cell==cell:occupied+=1
		for i in sim.workers.size():
			var w:Dictionary=sim.workers[i]
			if _assembly_clearance.has(i) or not w.vehicle.is_empty() or w.state=="evacuated" or w.cell!=cell or not w.path.is_empty():continue
			var dir:Vector2i=exits[occupied%exits.size()]
			var lateral:=Vector2i(-dir.y,dir.x)
			var spread:=.20 if occupied>=exits.size() else (-.18 if exits.size()==1 else 0.)
			var offset:=Vector3(dir.x,0,dir.y)*.71+Vector3(lateral.x,0,lateral.y)*spread
			var head_start:=minf(.23,float(w.progress)*.34) if w.state=="supply_deliver" else 0.
			_assembly_clearance[i]={"cell":cell,"shift":offset,"start":clock-head_start}
			occupied+=1
	var positions:Dictionary={}
	for i in _assembly_clearance:
		var entry:Dictionary=_assembly_clearance[i]
		var distance:=Vector2(sim.workers[i].pos).distance_to(Vector2(entry.cell))
		var eased:=smoothstep(0.,.26,clock-float(entry.start))*(1.-smoothstep(.06,.68,distance))
		if eased>0.:positions[i]={"shift":entry.shift,"amount":eased}
	return positions

func _clear_building_assembly(c:Vector2i)->void:
	if not _assembly_jobs.has(c):return
	var entry:Dictionary=_assembly_jobs[c]
	if is_instance_valid(entry.model):entry.model.show()
	if is_instance_valid(entry.node):
		entry.node.hide()
		entry.node.queue_free()
	_assembly_jobs.erase(c)

func _can_assemble_building(site:Dictionary)->bool:
	return _can_assemble_small_site(site) or (site.get("kind")=="super_teleport" and site.has("super_facing"))

func _super_assembly_clear(sim,anchor:Vector2i,data:Dictionary)->bool:
	var side:Vector2i=anchor+sim.super_side(data.super_facing)
	if not _revealed(sim,side):
		return false
	for w in sim.workers:
		if w.state=="evacuated":continue
		var point:=Vector2(w.pos)
		if point.distance_to(Vector2(anchor))<.64 or point.distance_to(Vector2(side))<.64:return false
	return true

# Instant construction in older authored missions is still immediate and
# functional. Only a new accepted click queues this optional presentation.
func note_instant_assembly(sim,cell:Vector2i)->void:
	var data:Dictionary=sim.structures.get(cell,{})
	if sim.finished or sim.failed or not _can_assemble_building(data) or not _revealed(sim,cell):return
	if data.kind=="super_teleport" and not _super_assembly_clear(sim,cell,data):return
	# Do not hide a new deck under an occupant of the physical footprint.
	for w in sim.workers:
		if w.state!="evacuated" and Vector2(w.pos).distance_to(Vector2(cell))<.64:return
	_instant_assembly_sites[cell]=data.kind

func _sync_building_assembly(sim)->void:
	var clock:float=sim.elapsed_active_seconds()
	for c in _assembly_jobs.keys():
		var entry:Dictionary=_assembly_jobs[c]
		if not buildings.has(c) or buildings[c].node!=entry.building or not sim.structures.has(c) or not _revealed(sim,c):
			_clear_building_assembly(c)
			continue
		var elapsed:=maxf(0.,clock-float(entry.start))
		if elapsed>=BUILDING_ASSEMBLY.duration(entry.kind) or sim.finished or sim.failed or (entry.kind=="super_teleport" and not _super_assembly_clear(sim,c,sim.structures[c])):
			_clear_building_assembly(c)
		else:BUILDING_ASSEMBLY.pose(entry.node,elapsed)
	var starts:=_prior_assembly_sites.duplicate()
	for c in _instant_assembly_sites:starts[c]=_instant_assembly_sites[c]
	_instant_assembly_sites.clear()
	for c in starts:
		if sim.construction_sites.has(c) or not _revealed(sim,c) or _assembly_jobs.has(c):continue
		var kind:String=starts[c]
		if sim.structures.get(c,{}).get("kind","")!=kind or not buildings.has(c) or sim.finished or sim.failed:continue
		var record:Dictionary=buildings[c]
		if record.get("full_power",false) or record.get("plant",false):continue
		var base:Node3D=record.node
		var model:=base.get_child(0) as Node3D
		if model==null:continue
		var foundation:Material=industrial_art._teleport_foundation_material if kind in ["teleport_pad","support_station"] else null
		if kind=="super_teleport":
			if not record.get("super_pad",false) or not _super_assembly_clear(sim,c,sim.structures[c]):continue
			foundation=_super_teleport_art._geo._teleport_foundation_material
		elif not model is MeshInstance3D:continue
		var animation:=BUILDING_ASSEMBLY.spawn(model,base,foundation,record.powered,kind)
		if animation==null:continue
		_assembly_jobs[c]={"node":animation,"building":base,"model":model,"start":clock,"kind":kind}
	_prior_assembly_sites.clear()
	for c in sim.construction_sites:
		if _can_assemble_building(sim.construction_sites[c]) and _revealed(sim,c):_prior_assembly_sites[c]=sim.construction_sites[c].kind

func _sync_experimental_plant_sites(sim) -> void:
	for c in _experimental_plant_sites.keys():
		if not sim.construction_sites.get(c, {}).has("plant_facing") or not _revealed(sim,c):
			_experimental_plant_sites[c].queue_free()
			_experimental_plant_sites.erase(c)
	for c in sim.construction_sites:
		var site: Dictionary = sim.construction_sites[c]
		if site.has("plant_facing") and _revealed(sim,c) and not _experimental_plant_sites.has(c):
			var root := _cell_root(c)
			_plant_installation(root, site.plant_facing, false, false)
			_experimental_plant_sites[c] = root

func _sync_full_power_sites(sim)->void:
	for c in _full_power_sites.keys():
		if not sim.construction_sites.get(c,{}).has("full_power_facing") or not _revealed(sim,c):
			_full_power_sites[c].hide()
			_full_power_sites[c].queue_free()
			_full_power_sites.erase(c)
	for c in sim.construction_sites:
		var site:Dictionary=sim.construction_sites[c]
		if site.has("full_power_facing") and _revealed(sim,c) and not _full_power_sites.has(c):
			var root:=_cell_root(c)
			var side:Vector2i=sim.super_side(site.full_power_facing)
			_piece(root,Vector3(side.x,.025,side.y),Vector3(.94,.05,.94),"43504a")
			_full_power_sites[c]=root

func _sync_geo_sites(sim) -> void:
	for c in _geology_sites.keys():
		var site: Dictionary = sim.construction_sites.get(c,{})
		if not site.has("geo_facing") or not _revealed(sim,c):
			_geology_sites[c].hide()
			_geology_sites[c].queue_free()
			_geology_sites.erase(c)
	for c in sim.construction_sites:
		var site: Dictionary = sim.construction_sites[c]
		if site.has("geo_facing") and _revealed(sim,c) and not _geology_sites.has(c):
			var root := _cell_root(c)
			root.rotation.y=atan2(float(site.geo_facing.x),float(site.geo_facing.y))
			root.add_child(_geology_art.extended_foundation(false))
			_geology_sites[c]=root

func _sync_refinery_sites(sim) -> void:
	for c in _refinery_sites.keys():
		var site:Dictionary=sim.construction_sites.get(c,{})
		if not site.has("refinery_facing") or not _revealed(sim,c):
			_refinery_sites[c].hide()
			_refinery_sites[c].queue_free()
			_refinery_sites.erase(c)
	for c in sim.construction_sites:
		var site:Dictionary=sim.construction_sites[c]
		if site.has("refinery_facing") and _revealed(sim,c) and not _refinery_sites.has(c):
			var root:=_cell_root(c)
			root.rotation.y=atan2(float(-site.refinery_facing.x),float(-site.refinery_facing.y))
			var slab:=_geology_art.extended_foundation(false)
			slab.name="RefineryFoundation"
			root.add_child(slab)
			_refinery_sites[c]=root

func _sync_workshop_hoists(sim)->void:
	var active:Dictionary={}
	for i in sim.workers.size():
		var w:Dictionary=sim.workers[i]
		if w.state=="upgrading_vehicle" and w.path.is_empty() and sim.structures.get(w.target,{}).has("workshop_facing"):
			active[w.target]=i
	for c in buildings:
		if not buildings[c].get("workshop",false): continue
		var hoist:=buildings[c].node.get_node("WorkshopHoist") as WorkshopHoist
		var index:int=active.get(c,-1)
		var w:Dictionary=sim.workers[index] if index>=0 else {}
		var progress:=float(w.get("progress",0.))
		hoist.pose(progress,index>=0,buildings[c].powered)
		var kind:String=w.get("vehicle","")
		var rig:=fleets.get(index) as Node3D
		var bit:Node3D
		if rig!=null and kind in ["granite_grinder","chrome_crusher"]:
			if w.get("scanner_upgrade_pending",false) and kind=="granite_grinder":
				bit=_vehicle_upgrade.apply_scanner(rig,false,true,false,true)
				kind="digger_scanner"
			elif w.get("engine_upgrade_pending",false):
				bit=rig.find_child("EngineKit",true,false) as Node3D
				kind="chrome_engine"
			else:
				bit=rig.find_child("Bit" if kind=="granite_grinder" else "DrillHead",true,false) as Node3D
		if rig!=null and kind in ["small_digger","small_truck"]:
			var truck:=kind=="small_truck"
			if w.get("scanner_upgrade_pending",false):
				bit=_vehicle_upgrade.apply_scanner(rig,false,true,truck)
				kind="digger_scanner"
			elif w.get("engine_upgrade_pending",false):
				bit=_vehicle_upgrade.apply_truck_engine(rig,false,true) if truck else rig.find_child("Wheel0",true,false) as Node3D
				kind="truck_engine" if truck else "digger_engine"
			elif not truck:
				bit=rig.find_child("Bit",true,false) as Node3D
		if rig!=null and kind=="loader_dozer":
			if w.get("scanner_upgrade_pending",false):
				bit=_vehicle_upgrade.apply_scanner(rig,false,true,false,false,false,true)
				kind="digger_scanner"
			elif w.get("engine_upgrade_pending",false):
				bit=_vehicle_upgrade.apply_dozer_engine(rig,false,true)
				kind="dozer_engine"
			else:
				bit=_vehicle_upgrade.apply_dozer_cargo(rig,false,true)
				kind="dozer_cargo"
		if rig!=null and kind=="hover_scout":
			if w.get("scanner_upgrade_pending",false):
				bit=_vehicle_upgrade.apply_scanner(rig,false,true,false,false,true)
				kind="digger_scanner"
			elif w.get("engine_upgrade_pending",false):
				bit=_vehicle_upgrade.apply_hover_engine(rig,false,true)
				kind="hover_engine"
		hoist.show_drill_part(kind,bit,_local_mesh_bounds(bit,Transform3D.IDENTITY) if bit!=null else AABB(),progress)

func _sync_super_sites(sim) -> void:
	for c in _super_sites.keys():
		if not sim.construction_sites.get(c,{}).has("super_facing") or not _revealed(sim,c):
			_super_sites[c].hide()
			_super_sites[c].queue_free()
			_super_sites.erase(c)
	for c in sim.construction_sites:
		var s:Dictionary=sim.construction_sites[c]
		if s.has("super_facing") and _revealed(sim,c) and not _super_sites.has(c):
			var root:=_cell_root(c)
			var side:Vector2i=sim.super_side(s.super_facing)
			_piece(root,Vector3(side.x,.025,side.y),Vector3(.94,.05,.94),"43504a")
			_super_sites[c]=root

# A physical installation on both reserved tiles, with the walkable yellow apron
# in front. Layout is authored, not based on an extracted retail model.
func _plant_installation(root: Node3D, facing: Vector2i, active: bool, finished: bool) -> void:
	var d := Vector3(facing.x,0,facing.y)
	var lateral := Vector3(-facing.y,0,facing.x)
	_piece(root,Vector3(0,0.021,0),Vector3(0.94,0.04,0.94),"43504a")
	for shift in [-0.36, 0.36]:
		for longitudinal in [-0.30, 0.0, 0.30]:
			var beam := _piece(root,lateral*shift+d*longitudinal+Vector3.UP*0.046,Vector3(0.11,0.018,0.22),"d9ad42")
			beam.rotation.y = atan2(float(facing.x),float(facing.y))
	for body_center in [-d, -d+lateral]:
		_piece(root,body_center+Vector3.UP*0.060,Vector3(0.92,0.12,0.92),"363c36")
		if not finished:
			for edge in [-0.33, 0.33]:
				_piece(root,body_center+lateral*edge+Vector3.UP*0.15,Vector3(0.13,0.085,0.13),"d2a02e")
	if not finished:
		return
	# Only the finished two-cell practice plant gets the authored converter.
	# Its bridge crosses the shared occupied body seam, never the walkable entry.
	var converter := POWER_BAY_AUX_MODEL.instantiate() as Node3D
	converter.position = -d+lateral
	converter.rotation.y = atan2(float(facing.x),float(facing.y))
	root.add_child(converter)
	var live := converter.find_child("LiveBus",true,false) as Node3D
	var idle := converter.find_child("IdleBus",true,false) as Node3D
	live.visible = active
	idle.visible = not active

func _sync_damage_markers(sim, structures: Dictionary) -> void:
	for c in _damage_markers.keys():
		if not _revealed(sim,c) or not buildings.has(c) or int(structures.get(c,{}).get("integrity",100)) >= 100:
			_damage_markers[c].queue_free()
			_damage_markers.erase(c)
	for c in structures:
		var integrity := int(structures[c].get("integrity",100))
		if integrity >= 100 or not buildings.has(c) or not _revealed(sim,c): continue
		if not _damage_markers.has(c):
			var new_marker := DAMAGE_MARKER.new()
			add_child(new_marker)
			_damage_markers[c] = new_marker
		var marker: Node3D = _damage_markers[c]
		if marker.get_meta("last_integrity",-1) != integrity:
			marker.call("configure", integrity, 1.0)
			marker.set_meta("last_integrity", integrity)
		marker.set_process(not animation_paused)
		var bounds: AABB = buildings[c].bounds
		marker.position = Vector3(c.x,maxf(0.44,bounds.end.y)+0.04,c.y)

func _remove_repair_job(c:Vector2i)->void:
	var entry:Dictionary=_repair_jobs[c]
	if is_instance_valid(entry.node):
		entry.node.hide();entry.node.queue_free()
	_repair_jobs.erase(c)

func _repair_angle(progress:float)->float:
	return sin(progress*TAU*3.)*.57

func _repair_bolt_turn(progress:float)->float:
	var work:=progress*3.
	return floorf(work)*.65+smoothstep(.0,.49,fposmod(work,1.))*.65

func _sync_repair_jobs(sim)->void:
	var live:Dictionary={}
	for w in sim.workers:
		if w.state!="repairing" or not w.path.is_empty() or float(w.get("stun",0.))>0.:continue
		var c:Vector2i=w.target
		if not buildings.has(c) or not _revealed(sim,c) or int(sim.structures.get(c,{}).get("integrity",100))>=100:continue
		var delta:=Vector2(w.cell-c)
		var dir:=Vector2i(signi(int(delta.x)),0) if absf(delta.x)>absf(delta.y) else Vector2i(0,signi(int(delta.y)))
		if dir==Vector2i.ZERO:continue
		live[c]={"dir":dir,"progress":float(w.progress)}
	for c in _repair_jobs.keys():
		var current:Dictionary=_repair_jobs[c]
		if not live.has(c) or buildings[c].node!=current.building or live[c].dir!=current.dir:_remove_repair_job(c)
	for c in live:
		var dir:Vector2i=live[c].dir
		if not _repair_jobs.has(c):
			var bounds:AABB=buildings[c].bounds
			var outward:=Vector3(dir.x,0,dir.y)
			var across:=outward.cross(Vector3.UP)
			var side_x:=bounds.end.x if dir.x>0 else bounds.position.x if dir.x<0 else 0.
			var side_z:=bounds.end.z if dir.y>0 else bounds.position.z if dir.y<0 else 0.
			var height:=clampf(.42,bounds.position.y+.10,maxf(bounds.position.y+.10,bounds.end.y-.10))
			var position:=Vector3(c.x+side_x,height,c.y+side_z)+across*.16+outward*.01
			var port:=Node3D.new()
			port.name="RepairServiceSocket";add_child(port)
			port.global_transform=Transform3D(Basis(Vector3.UP.cross(outward),Vector3.UP,outward),position)
			# Small mechanical service plate and actual rotating hex fastener.
			# It only exists while a miner is working, not an overhead marker.
			_piece(port,Vector3(0,0,-.013),Vector3(.171,.155,.066),"36464e","box")
			_piece(port,Vector3(0,0,.024),Vector3(.144,.128,.025),"80949a","box")
			var collar:=_piece(port,Vector3(0,0,.040),Vector3(.105,.085,.025),"c8a83d","box")
			var bolt:=Node3D.new();bolt.name="ServiceBolt";port.add_child(bolt);bolt.position.z=.071
			var shaft:=_piece(bolt,Vector3(0,0,-.015),Vector3(.052,.026,.052),"303b41","hex")
			shaft.rotation.x=PI*.5
			var nut:=_piece(bolt,Vector3.ZERO,Vector3(.058,.030,.058),"c3d0d4","hex")
			nut.rotation.x=PI*.5
			_piece(port,Vector3(-.052,-.049,.045),Vector3(.018,.018,.021),"20292e","box")
			_piece(port,Vector3(.052,.049,.045),Vector3(.018,.018,.021),"20292e","box")
			_repair_jobs[c]={"node":port,"building":buildings[c].node,"dir":dir}
		var entry:Dictionary=_repair_jobs[c]
		var nut:Node3D=entry.node.get_node("ServiceBolt")
		nut.rotation.z=_repair_bolt_turn(float(live[c].progress))
		entry.node.set_meta("repair_progress",float(live[c].progress))

func _sync_refinery_glows(sim, structures: Dictionary) -> void:
	var active := {}
	for w in sim.workers:
		if w.state in ["refinery_processing","auto_refine_cast"] and _revealed(sim,w.target) and bool(structures.get(w.target,{}).get("powered",false)):
			active[w.target] = clampf(float(w.progress),0.0,1.0)
	# The gray molded hopper is the exact existing authored mesh separated
	# from its material cohort. A finite inward tilt follows physical cast
	# progress, never a timer while a carrier is merely fetching ore.
	for c in buildings:
		if buildings[c].kind!="ore_refinery":continue
		var hopper:=buildings[c].node.get_node_or_null("ore_refinery/RefineryHopper") as Node3D
		if hopper==null:continue
		var p:float=active.get(c,0.)
		var envelope:=smoothstep(.08,.30,p)*(1.-smoothstep(.69,.94,p)) if active.has(c) else 0.
		hopper.rotation.x=-.12*envelope
		hopper.set_meta("casting_progress",p if active.has(c) else -1.)
	for c in _refinery_glows.keys():
		if not active.has(c):
			_refinery_glows[c].queue_free()
			_refinery_glows.erase(c)
	for c in active:
		if not _refinery_glows.has(c):
			var light := OmniLight3D.new()
			light.name = "CastingGlow"
			light.light_color = Color("#ffc867")
			light.omni_range = 1.55
			light.omni_attenuation = 0.85
			light.shadow_enabled = false
			add_child(light)
			var facing:Vector2i=structures[c].get("refinery_facing",Vector2i.ZERO)
			light.position = Vector3(c.x,0.38,c.y-0.18) if facing==Vector2i.ZERO else Vector3(c.x-facing.x,.38,c.y-facing.y)
			_refinery_glows[c] = light
		var heat: OmniLight3D = _refinery_glows[c]
		heat.light_energy = 0.33 + sin(PI*float(active[c]))*0.68

var _reserve_contact_art := RESERVE_CONTACT_ART.new()

func _sync_building(c: Vector2i, kind: String, on: bool, level := 1):
	var facing := Vector2i.DOWN
	var data: Dictionary = last_sim.structures.get(c,{}) if last_sim != null and "structures" in last_sim else {}
	var oriented := kind == "docks" and data.has("dock_facing")
	var plant := kind == "power_station" and data.has("plant_facing")
	var full_power:=kind=="power_station" and data.has("full_power_facing")
	var geo := kind == "geological_center" and data.has("geo_facing")
	var refinery := kind=="ore_refinery" and data.has("refinery_facing")
	var super_pad:=kind=="super_teleport" and data.has("super_facing")
	var workshop:=kind=="upgrade_station" and data.has("workshop_facing")
	if kind=="tool_store" and data.has("field_store_front"):
		facing=data.field_store_front
	elif full_power:
		facing=data.full_power_facing
	elif workshop:
		facing=data.workshop_facing
	elif super_pad:
		facing=data.super_facing
	elif refinery:
		facing=data.refinery_facing
	elif geo:
		facing=data.geo_facing
	elif plant:
		facing = data.plant_facing
	elif oriented:
		facing = data.dock_facing
	elif kind=="support_station" and last_sim!=null:
		var front:Vector2i=last_sim.support_service_facing(c)
		if front!=Vector2i.ZERO:facing=front
	elif kind=="teleport_pad":
		facing=data.get("pad_facing",Vector2i.DOWN)
		if not data.has("pad_facing") and last_sim!=null:
			for side in ADJACENT:
				if last_sim.roads.has(c+side):
					facing=side
					break
	elif kind == "docks":
		for side in ADJACENT:
			if kinds.get(c+side) == "water":
				facing = side
				break
	elif kind == "energy_fence":
		# A row of connected barriers aligns along the row. A standalone gate runs across the
		# travel direction indicated by adjacent walkable cells.
		var north_south := 0
		var east_west := 0
		for i in range(4):
			var neighbor := c + ADJACENT[i]
			var other: Dictionary = last_sim.structures.get(neighbor,{}) if last_sim != null and "structures" in last_sim else {}
			if other.get("kind") == "energy_fence" and _revealed(last_sim,neighbor):
				if i % 2 == 0: north_south += 3
				else: east_west += 3
			elif kinds.get(neighbor) in ["floor","base","rubble"]:
				if i % 2 == 0: east_west += 1
				else: north_south += 1
		if north_south > east_west: facing = Vector2i.RIGHT
	var previous: Dictionary = buildings.get(c,{})
	if previous.get("kind") == kind and previous.get("powered") == on and previous.get("level") == level and previous.get("facing") == facing and previous.get("oriented",false) == oriented and previous.get("plant",false) == plant and previous.get("geo",false) == geo and previous.get("refinery",false)==refinery and previous.get("super_pad",false)==super_pad and previous.get("workshop",false)==workshop and previous.get("full_power",false)==full_power:
		return
	var prior_motion: Node3D = previous.get("mechanism") if previous.get("kind") == kind else null
	var clock:float=_industrial_motion_time(last_sim) if last_sim!=null else 0.
	# Settle elapsed motion under the previous power state before replacing
	# the model. The new state begins from exactly this pose/velocity.
	if is_instance_valid(prior_motion) and prior_motion.has_method("checkpoint"):prior_motion.pose(clock)
	if not previous.is_empty():
		if kind in ["tool_store","power_station","support_station","geological_center","ore_refinery","super_teleport","energy_fence"] or full_power: previous.node.hide()
		previous.node.queue_free()
	var node := _structure(c,kind,on,level,facing,oriented,geo,refinery,super_pad,workshop,full_power)
	if kind=="tool_store" and data.has("field_store_front"):node.rotation.y=atan2(float(facing.x),float(facing.y))
	if plant:
		var model := node.get_child(0) as Node3D
		model.position -= Vector3(facing.x,0,facing.y)
		model.rotation.y = atan2(float(facing.x),float(facing.y))
		_plant_installation(node,facing,on,true)
	var bounds := _local_mesh_bounds(node,Transform3D(node.basis,Vector3.ZERO))
	if not bounds.has_volume():
		bounds = AABB(Vector3(-0.45,0,-0.45),Vector3(0.9,0.95,0.9))
	if geo:
		node.add_child(_geology_art.extended_foundation(true,on))
	# Fit inside the authored station deck. Attach after computing bounds so
	# contact lenses do not change selecting or the roof/cutaway calculation.
	if kind == "power_station" and not full_power and last_sim != null and last_sim.has_meta(&"stored_reserve_power"):
		node.get_child(0).add_child(_reserve_contact_art.create(on))
	# A passive retrofit stays inside the original deck and geometry bounds.
	# Install after measuring pick/cutaway extents and share the tower's yaw.
	if kind == "power_station" and level >= 2 and not full_power:
		node.get_child(0).add_child(POWER_TIER_II_MODEL.instantiate())
	var mechanism:Node3D
	if full_power:
		var activity:=FULL_POWER_ACTIVITY.new()
		var model:=node.get_child(0) as MeshInstance3D
		model.add_child(activity)
		activity.setup(model,c)
		activity.pose(last_sim.elapsed_active_seconds(),on)
		mechanism=activity
	else:
		mechanism=_industrial_motion.attach(node.get_child(0) as Node3D,kind,on,c,prior_motion,clock,_pending_industrial_history.get(c,{}))
	buildings[c] = {"node":node,"kind":kind,"powered":on,"level":level,"bounds":bounds,"facing":facing,"oriented":oriented,"plant":plant,"geo":geo,"refinery":refinery,"super_pad":super_pad,"workshop":workshop,"full_power":full_power,"mechanism":mechanism}

func _local_mesh_bounds(root: Node3D, tf: Transform3D, vehicle_only := false) -> AABB:
	if vehicle_only and (not root.visible or root.name in VEHICLE_MASS_EXCLUDED):
		return AABB()
	var bounds := AABB()
	if root is MeshInstance3D and root.mesh != null:
		bounds = tf * root.get_aabb()
	for child in root.get_children():
		if child is Node3D:
			var sub := _local_mesh_bounds(child,tf * child.transform,vehicle_only)
			if not sub.has_volume(): continue
			bounds = bounds.merge(sub) if bounds.has_volume() else sub
	return bounds

func _sync_rescue(sim):
	var stranded: Array = sim.stranded if "stranded" in sim else []
	for c in rescue.keys():
		if not stranded.has(c) or not _revealed(sim,c):
			rescue[c].hide()
			rescue[c].queue_free()
			rescue.erase(c)
	for c in stranded:
		if rescue.has(c) or not _revealed(sim,c): continue
		var m := _miner()
		m.position = Vector3(c.x,0,c.y)
		m.rotation.y = -0.5
		var marker := _frame("ffc077")
		marker.name = "RescueGroundMarker"
		marker.reparent(m,false)
		marker.position.y = 0.045
		marker.scale = Vector3(0.82,1.0,0.82)
		rescue[c] = m

# The Windows manual (p.41) uses red to mark an excavation charge order.
# Keep the new marks attached to the wall; only actual placement advances them.
func _sync_blast_marks(sim):
	var cells: Dictionary = sim.blast_cells if "blast_cells" in sim else {}
	if cells.is_empty() and blast_marks.is_empty():
		return
	var specialists := {}
	for worker in sim.workers:
		if worker.state == "blasting" and worker.path.is_empty() and cells.has(worker.target):
			specialists[worker.target] = worker
	for c in blast_marks.keys():
		if not cells.has(c) or not _revealed(sim,c) or not _high(kinds.get(c,"")):
			blast_marks[c].hide()
			blast_marks[c].queue_free()
			blast_marks.erase(c)
	for c in cells:
		if not _revealed(sim,c) or not _high(kinds.get(c,"")):
			continue
		if not blast_marks.has(c):
			var mark := _cell_root(c)
			mark.name = "ExcavationChargeMarker"
			var brackets := _frame("d83b48")
			var warning_material := StandardMaterial3D.new()
			warning_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			warning_material.albedo_color = Color("e03c48")
			for piece in brackets.get_children():
				piece.material_override = warning_material
			brackets.reparent(mark,false)
			brackets.name = "RedOrder"
			var meter := Node3D.new()
			meter.name = "PlacementMeter"
			mark.add_child(meter)
			_piece(meter,Vector3.ZERO,Vector3(.43,.035,.16),"452226")
			for i in 3:
				var lamp := _piece(meter,Vector3((i-1)*.119,.023,0),Vector3(.095,.023,.09),"fa5133","box",true)
				lamp.name = "Stage%d" % i
			blast_marks[c] = mark
		var mark: Node3D = blast_marks[c]
		var height := _wall_height(c)+.047
		mark.get_node("RedOrder").position.y = height
		var meter := mark.get_node("PlacementMeter") as Node3D
		meter.position.y = height
		meter.rotation.y = atan2(cam.global_basis.z.x,cam.global_basis.z.z)
		var worker: Dictionary = specialists.get(c,{})
		meter.visible = not worker.is_empty()
		if meter.visible:
			var progress := clampf(float(worker.progress),0.0,1.0)
			for i in 3:
				meter.get_node("Stage%d"%i).material_override = _material("ffc174" if progress >= float(i)/3.0 else "723333",progress >= float(i)/3.0)

func _sync_abandoned(sim):
	var cell := Vector2i(-1,-1)
	if "recover_cell" in sim: cell = sim.recover_cell
	elif "_recover_cell" in sim: cell = sim._recover_cell
	var recovered: bool = "recovered_vehicle" in sim and bool(sim.recovered_vehicle)
	var crew_boarded: bool = sim.workers.any(func(w): return w.get("recovery_rig",false))
	# Frozen Frenzy is a find-only objective. Unlike the driveable recovered
	# digger, this aircraft stays grounded after the objective is confirmed.
	var aircraft: bool = "recover_to_base" in sim and not bool(sim.recover_to_base)
	if not kinds.has(cell) or not _revealed(sim,cell) or (not aircraft and (recovered or crew_boarded)):
		if is_instance_valid(abandoned):
			abandoned.hide()
			abandoned.queue_free()
			abandoned = null
		return
	if is_instance_valid(abandoned) and abandoned.get_meta("rescue_aircraft",false) != aircraft:
		abandoned.hide()
		abandoned.queue_free()
		abandoned = null
	if not is_instance_valid(abandoned):
		abandoned = Node3D.new()
		abandoned.set_meta("rescue_aircraft",aircraft)
		add_child(abandoned)
		var wreck: Node3D
		if aircraft:
			wreck = TUNNEL_TRANSPORT_WRECK.instantiate() as Node3D
			wreck.name = "TunnelTransport"
			abandoned.add_child(wreck)
		else:
			wreck = _vehicle(abandoned,"small_digger")
			var empty_seat := wreck.find_child("Driver",true,false) as Node3D
			if empty_seat != null: empty_seat.hide()
		wreck.rotation.y = -0.75
		var footing := _piece(abandoned,Vector3(0,0.024,0),Vector3(0.82,0.035,0.82),"c08348","hex",true)
		footing.name = "RecoveryFooting"
		var pin := _piece(abandoned,Vector3(0,0.98 if aircraft else 0.91,0),Vector3(0.15,0.22,0.15),"ffbc57","tip",true)
		pin.name = "RecoveryBeacon"
		pin.rotation.x = PI
	abandoned.position = Vector3(cell.x,0,cell.y)
	abandoned.get_node("RecoveryFooting").visible = not recovered
	abandoned.get_node("RecoveryBeacon").visible = not recovered

func _sync_parked_vehicles(sim) -> void:
	var entries: Dictionary = sim.parked_vehicles if "parked_vehicles" in sim else {}
	for cell in parked.keys():
		var known: Dictionary = entries.get(cell,{})
		if not kinds.has(cell) or not _revealed(sim,cell) or known.get("kind","") != parked[cell].get_meta("vehicle",""):
			_remove_parked_vehicle(cell)
	for cell in entries:
		if not kinds.has(cell) or not _revealed(sim,cell):
			continue
		var record: Dictionary = entries[cell]
		var kind: String = record.get("kind","")
		if not kind in DRIVEABLE:
			continue
		var upgraded := bool(record.get("upgraded",false))
		var engine := bool(record.get("engine_upgraded",false))
		var scanner := bool(record.get("cutter_scanner" if kind=="large_laser_cutter" else "vehicle_scanner",false))
		var rig := parked.get(cell) as Node3D
		if rig != null and bool(rig.get_meta("kit_installed",false)) == upgraded and bool(rig.get_meta("engine_installed",false))==engine and bool(rig.get_meta("scanner_installed",false))==scanner:
			continue
		if rig == null:
			rig = _vehicle(self,kind)
			rig.name = "Parked_%s_%s" % [cell.x,cell.y]
			rig.rotation.y=deg_to_rad(float(record.get("yaw_deg",0)))
			rig.set_meta("vehicle",kind)
			var driver := rig.find_child("Driver",true,false) as Node3D
			if driver != null: driver.hide()
			if kind=="rapid_rider":
				var passenger:=rig.find_child("Passenger",true,false) as Node3D
				if passenger!=null:passenger.hide()
			parked[cell] = rig
		_vehicle_upgrade.apply(rig,kind,upgraded,engine,sim.classic_digger_upgrades())
		if kind=="large_laser_cutter":
			_apply_large_cutter_dual(rig,upgraded)
			_vehicle_upgrade.apply_scanner(rig,scanner,false,false,false,false,false,true)
			rig.set_meta("scanner_installed",scanner)
		rig.set_meta("kit_installed",upgraded)
		rig.set_meta("engine_installed",engine)
		if kind in ["small_digger","small_truck","granite_grinder","hover_scout","loader_dozer"]:
			_vehicle_upgrade.apply_scanner(rig,scanner,false,kind=="small_truck",kind=="granite_grinder",kind=="hover_scout",kind=="loader_dozer")
			rig.set_meta("scanner_installed",scanner)
			if kind=="small_truck":_vehicle_upgrade.apply_truck_engine(rig,engine)
			if kind=="hover_scout":_vehicle_upgrade.apply_hover_engine(rig,engine)
			if kind=="loader_dozer":
				_vehicle_upgrade.apply_dozer_rack(rig,engine or scanner or upgraded)
				_vehicle_upgrade.apply_dozer_engine(rig,engine)
				_vehicle_upgrade.apply_dozer_cargo(rig,upgraded)
		var model := rig.get_child(0) as Node3D
		var bounds := _local_mesh_bounds(model,model.transform,true)
		rig.set_meta("pick_bounds",bounds)
		# Static rigs rest on their skids or tires instead of idling above them.
		rig.position = Vector3(cell.x,-bounds.position.y*rig.scale.y,cell.y)
		if kind in ["rapid_rider","cargo_carrier"]:
			var heading:Vector2i=cell-record.dock_origin
			rig.position.y=-0.012 if kind=="cargo_carrier" else -0.009
			rig.rotation.y=atan2(float(heading.x),float(heading.y))
			if kind=="cargo_carrier":
				var ramp:=rig.find_child("BowRamp",true,false) as Node3D
				if ramp!=null:ramp.rotation.x=-.83
		if record.get("on_super_pad",false):
			var heading:Vector2i=sim.structures.get(cell,{}).get("super_facing",Vector2i.ZERO)
			if heading!=Vector2i.ZERO:
				var center:=Vector2(cell)+Vector2(sim.super_side(heading))*.5
				rig.position=Vector3(center.x,.13-bounds.position.y*rig.scale.y,center.y)
				rig.rotation.y=atan2(float(heading.x),float(heading.y))

func _remove_parked_vehicle(cell: Vector2i) -> void:
	var rig := parked.get(cell) as Node3D
	if is_instance_valid(rig):
		# Hide immediately, before queue_free runs at frame end. In the same
		# frame we may create the mounted version at exactly this location.
		rig.hide()
		rig.queue_free()
	parked.erase(cell)
	if selected_parked_vehicle == cell:
		selected_parked_vehicle = Vector2i(-1,-1)

func _sync_moored_rapid_riders(sim) -> void:
	var present := {}
	for i in sim.workers.size():
		var berth: Vector2i = sim.workers[i].get("rapid_berth",Vector2i(-1,-1))
		if kinds.get(berth,"") != "water" or not _revealed(sim,berth):
			continue
		present[i] = true
		if moored_rapid_riders.has(i):
			continue
		var rig := _vehicle(self,"rapid_rider")
		rig.name = "MooredRapidRider%d" % i
		rig.position = Vector3(berth.x,-0.009,berth.y)
		var heading := berth - Vector2i(sim.workers[i].cell)
		var owner:Vector2i=sim._dock_berth_owner(berth)
		if owner!=sim.NONE:heading=berth-owner
		rig.rotation.y = atan2(float(heading.x),float(heading.y)) if heading.length_squared() == 1 else 0.0
		for seat in ["Driver","Passenger"]:
			var crew := rig.find_child(seat,true,false) as Node3D
			if crew != null: crew.hide()
		moored_rapid_riders[i] = rig
	for i in moored_rapid_riders.keys():
		if present.has(i): continue
		moored_rapid_riders[i].hide()
		moored_rapid_riders[i].queue_free()
		moored_rapid_riders.erase(i)

func _sync_unclaimed_carrier(sim) -> void:
	var cell := Vector2i(-1,-1)
	if "cargo_carrier_cell" in sim: cell = sim.cargo_carrier_cell
	var recovered: bool = "cargo_carrier_recovered" in sim and bool(sim.cargo_carrier_recovered)
	if recovered or not _revealed(sim,cell) or kinds.get(cell,"") != "water":
		_clear_unclaimed_carrier()
		return
	if is_instance_valid(_unclaimed_carrier) and _unclaimed_carrier.get_meta("site") != cell:
		_clear_unclaimed_carrier()
	if not is_instance_valid(_unclaimed_carrier):
		var hull: Node3D = crew_art.carrier(false)
		hull.name = "UnclaimedCargoCarrier"
		hull.set_meta("site",cell)
		hull.set_meta("pick_bounds",_local_mesh_bounds(hull,hull.transform,true))
		hull.position = Vector3(cell.x,-.012,cell.y)
		add_child(hull)
		_unclaimed_carrier = hull

func _clear_unclaimed_carrier() -> void:
	if not is_instance_valid(_unclaimed_carrier): return
	_unclaimed_carrier.hide()
	_unclaimed_carrier.queue_free()
	_unclaimed_carrier = null

func _cargo_carrier_operator(sim, passenger_index: int) -> int:
	for i in sim.workers.size():
		var sailor: Dictionary = sim.workers[i]
		if sailor.get("vehicle","") == "cargo_carrier" and (int(sailor.get("carrier_passenger",-1)) == passenger_index or int(sailor.get("carrier_foot_passenger",-1)) == passenger_index):
			return i
	return -1

func _stowed(index: int) -> bool:
	return last_sim != null and index >= 0 and index < last_sim.workers.size() \
		and last_sim.workers[index].get("state","") == "carrier_stowed"

func _sync_carrier_decks(sim) -> void:
	# Sailor and passenger still own their regular worker/fleet nodes. Only
	# the passenger's scene transform changes while aboard, never sim data.
	for i in sim.workers.size():
		if not _stowed(i): continue
		var operator := _cargo_carrier_operator(sim,i)
		if not fleets.has(operator): continue
		var vessel: Node3D = fleets[operator]
		var miner := miners[i]
		if sim.workers[i].vehicle.is_empty():
			var seat := vessel.find_child("PassengerRight",true,false) as Node3D
			if seat == null: continue
			if miner.get_parent() != seat:
				miner.reparent(seat,false)
			miner.rotation = Vector3.ZERO
			miner.scale = Vector3.ONE * 0.76
			miner.position = Vector3.ZERO
			miner.visible = miners[operator].visible
			continue
		if not fleets.has(i): continue
		var deck := vessel.find_child("DeckCargo",true,false) as Node3D
		if deck == null: continue
		if miner.get_parent() != deck:
			miner.reparent(deck,false)
		var carried: Node3D = fleets[i]
		var fit := 1.0
		var bounds: AABB = carried.get_meta("pick_bounds",AABB())
		if bounds.has_volume():
			var span := bounds.size * carried.scale
			fit = minf(1.0,minf(1.82/span.z,1.02/span.x))
		miner.rotation = Vector3.ZERO
		miner.scale = Vector3.ONE*fit
		miner.position = Vector3(-bounds.get_center().x*carried.scale.x*fit,
			-bounds.position.y*carried.scale.y*fit,-bounds.get_center().z*carried.scale.z*fit)
		miner.visible = miners[operator].visible

func announce_carrier_transfer(index:int,shore:Vector2i,water:Vector2i)->void:
	var hull:=fleets.get(index) as Node3D
	if not is_instance_valid(hull) or hull.get_meta("vehicle","")!="cargo_carrier":return
	var toward:=Vector2(shore-water)
	if toward.length_squared()==1.0:
		WatercraftMotion.transfer(hull,atan2(toward.x,toward.y))

func _sync_slug_drains(sim):
	var drains: Dictionary = sim.slug_drains if "slug_drains" in sim else {}
	for c in _drain_marks.keys():
		if not drains.has(c) or float(drains[c]) <= 0.0 or not buildings.has(c) or not _revealed(sim,c):
			_drain_marks[c].queue_free()
			_drain_marks.erase(c)
	var now := _collapse_clock(sim)
	for c in drains:
		if float(drains[c]) <= 0.0 or not buildings.has(c) or not _revealed(sim,c): continue
		if not _drain_marks.has(c):
			var root := _cell_root(c)
			for i in range(8):
				var angle := i*TAU/8.0
				var dir := Vector3(sin(angle),0,cos(angle))
				var band := _piece(root,dir*0.49+Vector3.UP*0.058,Vector3(0.19,0.023,0.035),"bf64f0","box",true)
				band.rotation.y = angle
				if i % 2 == 1:
					var mote := _piece(root,dir*0.56+Vector3.UP*0.19,Vector3(0.031,0.12,0.031),"edabfe","hex",true)
					mote.name = "Mote%s" % i
			_drain_marks[c] = root
		var mark: Node3D = _drain_marks[c]
		var phase: float = now*5.0 + c.x*0.075 + c.y*0.12
		# A short falloff at the end of the actual outage visually settles
		# the energy motes without changing power recovery or threat timing.
		var strength:=smoothstep(0.0,0.55,float(drains[c]))
		mark.scale = Vector3(1.0+sin(phase)*0.041*strength,1.0,1.0+sin(phase)*0.041*strength)
		for j in [1,3,5,7]:
			var mote := mark.get_node("Mote%s" % j) as Node3D
			mote.position.y = 0.08 + (0.10 + 0.14*sin(phase+j))*strength
			mote.scale.y = .12*maxf(.001,strength)

func _sync_lost_hq(sim):
	var cell: Vector2i = sim.hq_cell if "hq_cell" in sim else Vector2i(-1,-1)
	var recovered: bool = "recovered_hq" in sim and bool(sim.recovered_hq)
	if not kinds.has(cell) or not _revealed(sim,cell) or recovered:
		if is_instance_valid(_hq_marker):
			_hq_marker.queue_free()
			_hq_marker = null
		return
	if not is_instance_valid(_hq_marker):
		_hq_marker = _cell_root(cell)
		var relay := Node3D.new()
		relay.name = "LostRelay"
		_hq_marker.add_child(relay)
		_piece(relay,Vector3(0,0.038,-0.05),Vector3(0.73,0.064,0.61),"263744","hex")
		_piece(relay,Vector3(-0.15,0.129,-0.09),Vector3(0.37,0.14,0.39),"4e6171")
		var panel := _piece(relay,Vector3(-0.15,0.215,0.026),Vector3(0.31,0.055,0.22),"687481")
		panel.rotation.x = -0.29
		_piece(relay,Vector3(-0.15,0.251,0.029),Vector3(0.19,0.017,0.115),"293e4b")
		for i in range(3):
			_piece(relay,Vector3(-0.228+i*0.081,0.255,0.058),Vector3(0.027,0.022,0.028),"edaa48","hex",true)
		_piece(relay,Vector3(0.20,0.20,-0.22),Vector3(0.035,0.30,0.035),"718b9c","round").rotation.z = -0.28
		var dish := _piece(relay,Vector3(0.24,0.351,-0.22),Vector3(0.19,0.037,0.19),"9dacae","round")
		dish.rotation.z = -0.49
		_piece(relay,Vector3(0.255,0.390,-0.22),Vector3(0.034,0.047,0.034),"f5b858","hex",true)
		# Distress signal atop the disabled outpost, independent of its power status.
		var beacon := Node3D.new()
		beacon.name = "DistressBeacon"
		_hq_marker.add_child(beacon)
		for x in [-1.0,1.0]:
			var arm := _piece(beacon,Vector3(float(x)*0.075,0.035,0),Vector3(0.192,0.051,0.042),"ffb748","box",true)
			arm.rotation.z = float(x)*0.52
		_piece(beacon,Vector3(0,0.12,0),Vector3(0.11,0.055,0.11),"ffe4a0","hex",true)
	var height := 0.73
	_hq_marker.get_node("LostRelay").visible = not buildings.has(cell)
	if buildings.has(cell):
		var bounds: AABB = buildings[cell].bounds
		height = bounds.end.y + 0.35
	_hq_marker.position = Vector3(cell.x,0,cell.y)
	_hq_marker.rotation.y = orbit
	var beacon := _hq_marker.get_node("DistressBeacon") as Node3D
	beacon.position.y = height + sin(Time.get_ticks_msec()*0.005)*0.045

func _sync_sonic_devices(sim) -> void:
	var visible_devices := {}
	for worker in sim.workers:
		if worker.state != "sonic_arming" or not _revealed(sim,worker.target):
			continue
		var cell: Vector2i = worker.target
		visible_devices[cell] = true
		if not _sonic_devices.has(cell):
			var device: Node3D = SLUG_REPELLENT_ART.new().create()
			device.name = "SlugRepellent_%d_%d" % [cell.x,cell.y]
			add_child(device)
			device.position = Vector3(cell.x,0.03,cell.y)
			_sonic_devices[cell] = device
		var lamp := _sonic_devices[cell].get_node_or_null("StatusLight") as Node3D
		if lamp != null:
			lamp.visible = int(worker.progress * 10.0) % 2 == 0
	for cell in _sonic_devices.keys():
		if not visible_devices.has(cell):
			_sonic_devices[cell].queue_free()
			_sonic_devices.erase(cell)

func announce_sonic_repellent(cell: Vector2i) -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color("#84fae3c2")
	var ring := TorusMesh.new()
	ring.inner_radius = 0.23
	ring.outer_radius = 0.27
	ring.rings = 24
	ring.ring_segments = 8
	var effect := MeshInstance3D.new()
	effect.name = "SlugRepellentWave"
	effect.mesh = ring
	effect.material_override = material
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(effect)
	effect.position = Vector3(cell.x,0.20,cell.y)
	_field_impulses.append({"kind":"sonic","node":effect,"start":_transient_clock(),"alpha":material.albedo_color.a})

func _sync_static_terrain(sim, fresh: bool) -> bool:
	var terrain_cells: Dictionary = sim.cells
	var fog: bool = "fog_enabled" in sim and sim.fog_enabled
	var revealed: Dictionary = sim.revealed if fog and "revealed" in sim else {}
	var rubble_layers: Dictionary = sim.rubble_depth if "rubble_depth" in sim else {}
	# Track only material explicitly staged in this expedition. No actor,
	# readout, reserve or variant is created behind unexplored fog.
	var crystal_layers:Dictionary={}
	var ore_layers:Dictionary={}
	var shore:Dictionary={}
	if sim.resource_priority.get("uneven_shore",false):
		for c:Vector2i in CAVERN_ART.Shore.CELLS:
			if _revealed(sim,c) and not sim.roads.has(c):shore[c]=sim.shore_grade(c)
	for c:Vector2i in sim.staged_seams:
		if not _revealed(sim,c):continue
		var mineral:String=sim.staged_seam_material(c)
		var left:int=sim.staged_seam_remaining(c)
		if left<=0 or terrain_cells.get(c)!=mineral:continue
		if mineral=="crystal":crystal_layers[c]=left
		elif mineral=="ore":ore_layers[c]=left
	# Tile inputs are scalar values, so shallow copies capture in-place sim
	# edits without retaining mutable dictionaries by reference.
	if (not fresh and fog == _terrain_fog_snapshot and terrain_cells == _terrain_cells_snapshot
			and revealed == _terrain_reveal_snapshot and rubble_layers == _terrain_rubble_snapshot and crystal_layers==_terrain_crystal_snapshot and ore_layers==_terrain_ore_snapshot and shore==_shore_grade_snapshot):
		return false
	_terrain_fog_snapshot = fog
	_terrain_cells_snapshot = terrain_cells.duplicate()
	_terrain_reveal_snapshot = revealed.duplicate()
	_terrain_rubble_snapshot = rubble_layers.duplicate()
	var old_crystal_layers:=_terrain_crystal_snapshot
	var old_shore:=_shore_grade_snapshot
	_shore_grade_snapshot=shore
	var old_ore_layers:=_terrain_ore_snapshot
	_terrain_ore_snapshot=ore_layers
	_terrain_crystal_snapshot=crystal_layers
	for c in sim.cells:
		var shown := _visible_kind(sim,c)
		var neighbors := _tile_neighbors(sim,c,shown)
		var previous: String = kinds.get(c,"")
		var old_depth: int = _rubble_tiers.get(c,0)
		var depth := clampi(int(rubble_layers.get(c,1)),1,3) if shown == "rubble" else 0
		var crystal_units:int=crystal_layers.get(c,0)
		var ore_units:int=ore_layers.get(c,0)
		if previous != shown or topology.get(c,0) != neighbors or old_depth != depth or int(old_crystal_layers.get(c,0))!=crystal_units or int(old_ore_layers.get(c,0))!=ore_units or old_shore.get(c,0)!=shore.get(c,0):
			var fall_height := _wall_height(c)
			_tile(c,shown,neighbors,depth,crystal_units,ore_units,shore.get(c,0))
			if not fresh and previous not in ["","fog"] and not _ceiling_bursts.has(c) and (depth > old_depth or (_high(previous) and shown in ["floor","rubble"])):
				# A broken path emits ground-level metal fragments, not a
				# second rockfall from the ceiling.
				if not sim.monsters.any(func(m):return m.get("road_stamp_hit",false) and m.cell==c):
					_add_rockfall(sim,c,previous,fall_height)
	return true


func announce_depot_crystal_receipt(at:=Vector2i(-1,-1)) -> void:
	if last_sim!=null and at!=Vector2i(-1,-1):
		# An oriented field depot retains its own physical intake even when
		# it becomes the primary store. The old centre-based effect is not it.
		if last_sim.structures.get(at,{}).has("field_store_front"):
			if not _field_store_receipts.has(at):_field_store_receipts[at]=DepotReceipt.new()
			_field_store_receipts[at].trigger();return
		if at!=last_sim.base:return
	_depot_receipt.trigger()

func _record_pedestrian_route(index:int,from:Vector2,to:Vector2)->void:
	var segments:Array=_foot_route_segments.get(index,[])
	segments.append([from,to])
	_foot_route_segments[index]=segments

# Wheel art consumes actual route distance, including both sides of a
# corner within a single slow display interval. Do not count teleports,
# mounting, deck decoration, carried hulls or an unadvanced redraw.
func _record_road_route(index:int,kind:String,from:Vector2,to:Vector2)->void:
	if kind not in ROAD_WHEEL_KINDS:return
	var entry:Dictionary=_road_route_lengths.get(index,{})
	var prior:=float(entry.get("distance",0.)) if entry.get("kind","")==kind else 0.
	_road_route_lengths[index]={"kind":kind,"distance":prior+from.distance_to(to)}

func _foot_route_point(segments:Array,offset:float)->Vector3:
	var distance:=maxf(0.,offset)
	for segment in segments:
		var start:Vector2=segment[0];var end:Vector2=segment[1]
		var length:=start.distance_to(end)
		if distance<=length and length>.00001:
			var at:=start.lerp(end,distance/length)
			return Vector3(at.x,0.,at.y)
		distance-=length
	var last:Vector2=segments.back()[1]
	return Vector3(last.x,0.,last.y)

func render(sim, frame_delta: float = -1.0):
	_restore_rock_toss_rigs()
	_restore_arrival_poses()
	_restore_follow_body_pose()
	var fresh: bool = last_sim != sim or size_cells != Vector2i(sim.width,sim.height)
	if fresh:
		if is_instance_valid(_foot_motion_source):
			if _foot_motion_source.pedestrian_route_motion.is_connected(_record_pedestrian_route):_foot_motion_source.pedestrian_route_motion.disconnect(_record_pedestrian_route)
			if _foot_motion_source.vehicle_route_segment.is_connected(_record_road_route):_foot_motion_source.vehicle_route_segment.disconnect(_record_road_route)
		_foot_motion_source=sim
		_foot_motion_source.pedestrian_route_motion.connect(_record_pedestrian_route)
		_foot_motion_source.vehicle_route_segment.connect(_record_road_route)
		_foot_route_segments.clear();_road_route_lengths.clear()
		for c in _assembly_jobs.keys():_clear_building_assembly(c)
		_prior_assembly_sites.clear()
		_instant_assembly_sites.clear()
		_construction_spots.clear()
		_assembly_clearance.clear()
		_clear_mining_visuals()
		_clear_departure_shimmers()
		_clear_field_impulses()
		for old in _geology_sites.values():
			old.hide()
			old.queue_free()
		_geology_sites.clear()
		for old in _refinery_sites.values():
			old.hide()
			old.queue_free()
		_refinery_sites.clear()
		for old in _super_sites.values():
			old.hide()
			old.queue_free()
		_super_sites.clear()
		for old in _full_power_sites.values():
			old.hide()
			old.queue_free()
		_full_power_sites.clear()
		_depot_receipt.reset()
		for receipt in _field_store_receipts.values():receipt.reset()
		_field_store_receipts.clear()
		for device in _sonic_devices.values(): device.queue_free()
		_sonic_devices.clear()
		last_sim = sim
		for t in terrain.values(): t.queue_free()
		terrain.clear()
		kinds.clear()
		topology.clear()
		_rubble_tiers.clear()
		_liquid_flow=_pending_liquid_history
		_pending_liquid_history={}
		_liquid_dirty = true
		if _wake_strength > 0.0:
			for mat in _water_materials.values(): mat.set_shader_parameter("wake_strength",0.0)
		_wake_strength = 0.0
		_wake_ship = Vector4(0.0,0.0,0.0,1.0)
		_wake_geometry=Vector2(.64,.27)
		_clear_collapse()
		_terrain_revision += 1
		_clear_discovery_waves()
		_wall_armor.clear()
		for c in _brace_installations.keys(): _remove_brace_installation(c)
		for mark in _reinforcing_marks.values(): mark.queue_free()
		_reinforcing_marks.clear()
		_wall_cutaway.clear()
		_wall_cutaway_signature = -1
		for crack in _erosion_marks.values(): crack.queue_free()
		_erosion_marks.clear()
		for item in roads.values(): item.node.queue_free()
		roads.clear()
		_road_seats.clear()
		for item in buildings.values(): item.node.queue_free()
		buildings.clear()
		for seam in _recharge_nodes.values(): seam.queue_free()
		_recharge_nodes.clear()
		for pit in _slug_holes.values():pit.queue_free()
		_slug_holes.clear()
		for tag in _damage_markers.values(): tag.queue_free()
		_damage_markers.clear()
		for cell in _repair_jobs.keys(): _remove_repair_job(cell)
		for heat in _refinery_glows.values(): heat.queue_free()
		_refinery_glows.clear()
		for item in markers.values(): item.queue_free()
		markers.clear()
		for item in blast_marks.values(): item.queue_free()
		blast_marks.clear()
		_clear_crew_vitals()
		for m in miners: m.queue_free()
		fleets.clear()
		_miner_drill_fx.clear()
		_held_drill_slots.clear()
		_rig_cuttings.clear()
		_clear_unclaimed_carrier()
		for c in parked.keys(): _remove_parked_vehicle(c)
		for vessel in moored_rapid_riders.values(): vessel.queue_free()
		moored_rapid_riders.clear()
		for item in rescue.values(): item.queue_free()
		rescue.clear()
		for item in arachnids: item.queue_free()
		arachnids.clear()
		for monster in _monster_models.values(): monster.queue_free()
		_monster_models.clear()
		for mark in _drain_marks.values(): mark.queue_free()
		_drain_marks.clear()
		if is_instance_valid(_hq_marker): _hq_marker.queue_free()
		_hq_marker = null
		miners.clear()
		camera_worker = 0
		_cursor_heading_owner = -1
		_follow_snap = true
		_frame_board(sim)
	_sync_static_terrain(sim, fresh)
	_sync_liquid_flow()
	_sync_liquid_clock(sim)
	_sync_unknown_cap()
	_update_reveal_framing(sim)
	_sync_discovery()
	_sync_reinforcement(sim)
	_sync_infrastructure(sim)
	_pending_industrial_history.clear()
	_sync_depleted_stock(sim)
	_sync_road_seating(sim)
	_sync_building_assembly(sim)
	_sync_repair_jobs(sim)
	_sync_recharge_seams(sim)
	_sync_exposed_slug_holes(sim)
	_sync_erosion(sim)
	_sync_rescue(sim)
	_sync_spiders(sim)
	_sync_monsters(sim)
	_sync_blast_marks(sim)
	_sync_abandoned(sim)
	_sync_parked_vehicles(sim)
	_sync_unclaimed_carrier(sim)
	_sync_moored_rapid_riders(sim)
	_sync_slug_drains(sim)
	_sync_lost_hq(sim)
	_sync_sonic_devices(sim)
	for c in markers.keys():
		if not sim.queued.has(c) or not _revealed(sim,c):
			markers[c].queue_free()
			markers.erase(c)
	for c in sim.queued:
		if not _revealed(sim,c): continue
		if not markers.has(c):
			markers[c] = _frame("ffb22f")
		markers[c].position = Vector3(c.x,_marker_height(c),c.y)
	while miners.size() > sim.workers.size():
		fleets.erase(miners.size()-1)
		miners.pop_back().queue_free()
	var wake_strength := 0.0
	var wake_ship := _wake_ship
	var wake_geometry:=_wake_geometry
	var frame_dt := clampf(frame_delta if frame_delta >= 0.0 else get_process_delta_time(),1.0/120.0,0.06)
	if not animation_paused:
		_idle_fallback_time += frame_dt
	var animation_time: float = sim.elapsed_active_seconds() if "elapsed_ticks" in sim and sim.elapsed_ticks >= 0 else _idle_fallback_time
	var working_drills := {}
	var cutting_rigs := {}
	var foot_contacts: Array[Dictionary] = []
	var pedestrian_routes:=_foot_route_segments
	_foot_route_segments={}
	var vehicle_routes:=_road_route_lengths
	_road_route_lengths={}
	var apron_owners: Dictionary = sim.geology_apron_owners(sim.structures,sim.construction_sites)
	var construction_spots:=_sync_construction_spots(sim)
	var assembly_clearance:=_sync_assembly_clearance(sim,animation_time)
	# On Continue there is no previous visual rig. One idle pedestrian at
	# an ordinary store needs the same open deck as a group; otherwise the
	# real housing occludes the body and its ordinary depth-tested pick.
	# Modern oriented stores keep their actual neighbouring door.
	var legacy_depot_deck:bool=not sim.structures.get(sim.base,{}).has("field_store_front")
	var visible_legacy_depot:bool=legacy_depot_deck and buildings.has(sim.base) and _revealed(sim,sim.base) and sim.structures.get(sim.base,{}).get("kind","")=="tool_store"
	var restored_deck_stop:bool=visible_legacy_depot and fresh and sim.elapsed_ticks>0
	for i in range(sim.workers.size()):
		var worker: Dictionary = sim.workers[i]
		var cell: Vector2i = worker.cell
		var smooth: Vector2 = worker.get("pos",Vector2(cell))
		var p := Vector3(smooth.x,0,smooth.y)
		var walk_cell := Vector2i(roundi(smooth.x),roundi(smooth.y))
		var apron_anchor:Vector2i=apron_owners.get(walk_cell,walk_cell)
		var portal_heading:Vector2i=sim.structures.get(apron_anchor,{}).get("super_facing",Vector2i.ZERO)
		var small_portal_heading:Vector2i=sim.structures.get(walk_cell,{}).get("pad_facing",Vector2i.ZERO)
		var landing:bool = portal_heading!=Vector2i.ZERO and worker.get("vehicle","") in ["loader_dozer","granite_grinder","chrome_crusher","large_laser_cutter"]
		if portal_heading!=Vector2i.ZERO:
			var offset:=smooth-Vector2(walk_cell)
			var ramp:=1.0-smoothstep(.30,.49,maxf(absf(offset.x),absf(offset.y)))
			p.y=.089*ramp
			if landing:
				var center:=Vector2(apron_anchor)+Vector2(sim.super_side(portal_heading))*.5
				p.x=lerpf(p.x,center.x,ramp)
				p.z=lerpf(p.z,center.y,ramp)
				p.y=.13*ramp
		elif sim.structures.get(walk_cell,{}).get("kind","")=="teleport_pad":
			var offset:=smooth-Vector2(walk_cell)
			var ramp:=1.0-smoothstep(.30,.49,maxf(absf(offset.x),absf(offset.y)))
			p.y=.223*ramp
			if small_portal_heading!=Vector2i.ZERO and not worker.get("vehicle","").is_empty():
				p+=Vector3(small_portal_heading.x,0,small_portal_heading.y)*.14*ramp
		elif sim.structures.get(walk_cell,{}).get("kind","")=="docks":
			var offset:=smooth-Vector2(walk_cell)
			p.y=.176*(1.0-smoothstep(.30,.49,maxf(absf(offset.x),absf(offset.y))))
		elif apron_owners.has(walk_cell):
			var offset := smooth-Vector2(walk_cell)
			# Feet/vehicle tires rise onto the slab rather than sinking into it.
			p.y=.087*(1.0-smoothstep(.35,.48,maxf(absf(offset.x),absf(offset.y))))
		elif _shore_grade_snapshot.has(walk_cell) and not _stowed(i):
			p.y=CAVERN_ART.Shore.height(_shore_grade_snapshot[walk_cell],smooth-Vector2(walk_cell))
		elif worker.vehicle.is_empty() and not _stowed(i) and kinds.get(walk_cell)=="rubble" and not sim.roads.has(walk_cell) and not sim.structures.has(walk_cell) and not sim.construction_sites.has(walk_cell):
			var rubble_tile:=terrain.get(walk_cell) as MeshInstance3D
			if rubble_tile!=null and rubble_tile.visible:
				p.y=cavern_art.rubble_foot_height(rubble_tile,smooth-Vector2(walk_cell))
		# The front landing deck is above the floor; keep the presentation
		# out of the store housing without moving the logical worker tile.
		var at_depot := Vector2(sim.base)
		var dock_delta := smooth-at_depot
		var dock_distance := dock_delta.length()
		var returning:bool=worker.state=="hauling" and worker.cargo in ["ore","crystal"]
		# Exercise takes place on the visible depot landing too. A cold
		# Continue during belt training must not bury the worker in the store.
		var getting_tool:bool=worker.state in ["fetching_tool","upgrading_belt"] and worker.target==sim.base
		var docked:bool=i<miners.size() and miners[i].has_meta(&"depot_berth")
		var restore_stop:bool=restored_deck_stop and dock_distance<.002 and worker.state=="idle"
		# An ordinary right-click walk to the store is also a real arrival
		# on its existing landing. Blend the same approach offset while the
		# miner walks; if the display skipped the last moving frame, a
		# recorded physical foot segment still establishes the landing.
		var walking_to_depot:bool=visible_legacy_depot and ((worker.state=="direct_move" and worker.target==sim.base) or (worker.state=="idle" and dock_distance<.002 and pedestrian_routes.has(i)))
		# An adjacent building foundation can lie inside the store's visual
		# landing radius. Blend out that deck offset as actual construction
		# carriers reach their own worksite, even when only one is delivering.
		# Never add full depot and construction poses to the same worker.
		var work_spot:Dictionary=construction_spots.get(i,{})
		var site_amount:float=work_spot.get("amount",0.)
		var supply_site:Vector2i=worker.get("supply_site",Vector2i(-1,-1))
		if worker.vehicle.is_empty() and sim.construction_sites.has(supply_site) and _revealed(sim,supply_site):
			site_amount=maxf(site_amount,1.-smoothstep(.10,.73,smooth.distance_to(Vector2(supply_site))))
		var intake_anchor:=Vector2i(-1,-1)
		var intake_stop:=Vector3.INF
		if worker.vehicle.is_empty() and "resource_priority" in sim and sim.resource_priority.get("field_crystal_intake",false):
			var plant_cargo:bool=returning and worker.cargo=="crystal" and not worker.get("refund_crystals",0)
			var end:Vector2i=worker.path.back() if plant_cargo and not worker.path.is_empty() else cell
			var plant:Dictionary=sim.structures.get(end,{})
			if (plant_cargo or worker.has("intake_landing")) and plant.get("kind","")=="power_station" and _revealed(sim,end) and not plant.has("full_power_facing") and not plant.has("plant_facing"):
				intake_anchor=end
				var intake_berth:Vector2i=worker.get("intake_landing",Vector2i(-1,0))
				var side:=Vector2i.DOWN
				if intake_berth.x>=0:side=sim.DIRECTIONS[intake_berth.x]
				elif plant_cargo and not worker.path.is_empty():
					var from:Vector2i=worker.path[-2] if worker.path.size()>1 else cell
					side=from-end
				intake_stop=_intake_landing_pose(worker,end,side,intake_berth.y,p.y)
		var deck_amount:=0. if intake_anchor!=Vector2i(-1,-1) else 1.-site_amount
		var berth:=-1
		if legacy_depot_deck and worker.vehicle.is_empty() and dock_distance<1.38 and deck_amount>.001 and (returning or getting_tool or docked or restore_stop or walking_to_depot):
			berth=_depot_berth(i)
			var stop:=_depot_berth_point(berth)
			var lift:=1.0-smoothstep(.15,.80,dock_distance)
			var approach:=1.-smoothstep(.0,1.10,dock_distance)
			p.y+=stop.y*lift*deck_amount
			p.z+=stop.z*approach*deck_amount
			p.x+=stop.x*(1.-smoothstep(.15,1.25,dock_distance))*deck_amount
			if dock_delta.y<0. and dock_distance>.002:
				var rear:=clampf(-dock_delta.y/dock_distance,0.,1.)
				var side:=signf(dock_delta.x) if absf(dock_delta.x)>.05 else (-1. if stop.x<0. else 1.)
				p.x+=side*.94*rear*sin(PI*clampf(dock_distance/1.38,0.,1.))*deck_amount
		elif docked:
			miners[i].remove_meta("foot_dock")
			miners[i].remove_meta(&"depot_berth")
		if intake_stop.is_finite():p=intake_stop
		var nominal:=p
		if not work_spot.is_empty():
			p+=Vector3(work_spot.shift)
			if sim.construction_sites.has(work_spot.cell):
				p.y=maxf(p.y,.083*float(work_spot.amount))
		var exit_view:Dictionary=assembly_clearance.get(i,{})
		if not exit_view.is_empty():
			p=p.lerp(Vector3(nominal.x,0,nominal.z)+Vector3(exit_view.shift),float(exit_view.amount))
		if i >= miners.size():
			var new_miner := _miner()
			miners.append(new_miner)
			new_miner.position = p
		var miner := miners[i]
		if berth>=0:
			miner.set_meta("foot_dock",true)
			miner.set_meta(&"depot_berth",berth)
		if worker.state == "evacuated":
			miner.hide()
			continue
		var stowed := _stowed(i)
		if not stowed and miner.get_parent() != self:
			var heading := miner.global_rotation.y
			miner.reparent(self,false)
			miner.scale = Vector3.ONE
			miner.rotation = Vector3(0,heading,0)
		miner.visible = not stowed and _revealed(sim,Vector2i(roundi(smooth.x),roundi(smooth.y)))
		var movement := p - miner.position
		if not stowed: miner.position = p
		var vehicle: String = worker.get("vehicle","")
		var changed_mount:bool=miner.get_meta("last_render_vehicle","")!=vehicle
		miner.set_meta("last_render_vehicle",vehicle)
		var driver := vehicle in DRIVEABLE
		if driver and (not fleets.has(i) or fleets[i].get_meta("vehicle") != vehicle):
			if fleets.has(i): fleets[i].queue_free()
			fleets[i] = _vehicle(miner,vehicle)
			fleets[i].set_meta("vehicle",vehicle)
		var suit := miner.get_node("Suit") as Node3D
		suit.visible = not driver
		if fleets.has(i):
			fleets[i].visible = driver
		if driver:
			var rig: Node3D = fleets[i]
			var upgraded := bool(worker.get("vehicle_upgraded",false))
			var engine_installed := bool(worker.get("engine_upgraded",false))
			if bool(rig.get_meta("kit_installed",false)) != upgraded or bool(rig.get_meta("engine_installed",false))!=engine_installed:
				_vehicle_upgrade.apply(rig,vehicle,upgraded,engine_installed,sim.classic_digger_upgrades())
				rig.set_meta("kit_installed",upgraded)
				rig.set_meta("engine_installed",engine_installed)
			if vehicle in ["small_digger","small_truck","granite_grinder","hover_scout","loader_dozer"]:
				var scanner:=_vehicle_upgrade.apply_scanner(rig,bool(worker.get("vehicle_scanner",false)),bool(worker.get("scanner_upgrade_pending",false)),vehicle=="small_truck",vehicle=="granite_grinder",vehicle=="hover_scout",vehicle=="loader_dozer")
				if vehicle=="small_truck":_vehicle_upgrade.apply_truck_engine(rig,engine_installed,bool(worker.get("engine_upgrade_pending",false)))
				if vehicle=="hover_scout":_vehicle_upgrade.apply_hover_engine(rig,engine_installed,bool(worker.get("engine_upgrade_pending",false)))
				if vehicle=="loader_dozer":
					_vehicle_upgrade.apply_dozer_rack(rig,engine_installed or bool(worker.get("vehicle_scanner",false)) or upgraded)
					_vehicle_upgrade.apply_dozer_engine(rig,engine_installed,bool(worker.get("engine_upgrade_pending",false)))
					_vehicle_upgrade.apply_dozer_cargo(rig,upgraded,worker.state=="upgrading_vehicle" and not worker.get("engine_upgrade_pending",false) and not worker.get("scanner_upgrade_pending",false))
				if scanner!=null and scanner.visible and not animation_paused and not stowed and frame_delta!=0.0:
					scanner.get_node("ScannerAntenna").rotate_y(frame_dt*1.25)
			if vehicle=="large_laser_cutter":
				_apply_large_cutter_dual(rig,upgraded)
				var scanner:=_vehicle_upgrade.apply_scanner(rig,bool(worker.get("cutter_scanner",false)),bool(worker.get("scanner_upgrade_pending",false)),false,false,false,false,true)
				if scanner!=null and scanner.visible and not animation_paused and not stowed and frame_delta!=0.0:scanner.get_node("ScannerAntenna").rotate_y(frame_dt*1.25)
			if vehicle=="chrome_crusher":
				var engine:=rig.find_child("EngineKit",true,false) as Node3D
				if engine!=null: engine.visible=bool(worker.get("engine_upgraded",false))
		if stowed:
			continue
		if not driver and _selected_driller_is_held(sim,i):
			_pose_held_driller(sim,i,miner,suit,worker)
			continue
		var horizontal := Vector2(movement.x,movement.z)
		var motion:Dictionary=vehicle_routes.get(i,{})
		var road_travel:=float(motion.get("distance",0.)) if not animation_paused and motion.get("kind","")==vehicle else 0.
		var previous_heading:=miner.rotation.y
		var calibrated_foot: bool = not driver and "work_tempo" in sim and sim.work_tempo == PcTempo.STANDARD
		var gait: float = miner.get_meta("gait",0.0)
		if horizontal.length_squared() > 0.00001:
			var heading := atan2(movement.x,movement.z)
			if calibrated_foot:
				miner.set_meta("turn_heading",heading)
			else:
				miner.rotation.y = heading
			gait += horizontal.length()*17.0
			miner.set_meta("gait",gait)
		if small_portal_heading!=Vector2i.ZERO and driver and worker.state=="idle" and worker.path.is_empty():
			miner.rotation.y=atan2(float(small_portal_heading.x),float(small_portal_heading.y))
		if landing and worker.state=="idle" and worker.path.is_empty():
			miner.rotation.y=atan2(float(portal_heading.x),float(portal_heading.y))
		if calibrated_foot and miner.has_meta("turn_heading") and not animation_paused:
			miner.rotation.y = rotate_toward(miner.rotation.y,float(miner.get_meta("turn_heading")),7.6*frame_dt)
		# A miner walking up from the side must not rotate a stationary rig.
		# The saved pose lasts only until its first real movement or drill turn.
		if driver and worker.has("mounted_yaw_deg"):
			miner.rotation.y=deg_to_rad(float(worker.mounted_yaw_deg))
		if not work_spot.is_empty() and _construction_setdown_amount(worker)>0. and not animation_paused:
			miner.rotation.y=rotate_toward(miner.rotation.y,float(work_spot.facing),11.*frame_dt)
		_miner_walk.clear_idle_helmet_pose(suit)
		_clear_rockfall_reaction(suit)
		var route_segments:Array=pedestrian_routes.get(i,[])
		var foot_travel:=0.
		for segment in route_segments:foot_travel+=Vector2(segment[0]).distance_to(Vector2(segment[1]))
		var foot_swing := _miner_walk.pose(suit,0.0 if animation_paused else foot_travel,0.0 if animation_paused else frame_dt,not driver,true)
		var manual_reach:=_manual_drop_reach(i,worker,animation_time)
		var fetching := not driver and miner.visible and _depot_pickup_active(sim,worker)
		if fetching:
			# Legacy store deck faces +Z; an oriented primary is served from
			# its actual neighbouring door, with no slide into the building.
			var to_store:=Vector2(worker.target-worker.cell)
			miner.rotation.y=atan2(to_store.x,to_store.y) if to_store.length_squared()>0.0 else PI
			var pickup := float(worker.progress)
			manual_reach = maxf(manual_reach,.82*smoothstep(0.0,.38,pickup)*(1.0-smoothstep(.55,1.0,pickup)))
		if not driver and worker.state == "blasting" and worker.path.is_empty() and _revealed(sim,worker.target):
			var to_wall := Vector2(worker.target)-smooth
			if to_wall.length_squared()>.01:
				miner.rotation.y=atan2(to_wall.x,to_wall.y)
			var progress := float(worker.progress)
			manual_reach = maxf(manual_reach,smoothstep(0.0,.37,progress)*(1.0-smoothstep(.52,.98,progress)))
		var panic:=_bat_panic_amount(i,worker,animation_time)
		var slipping:=_spider_slip_amount(i,worker,animation_time)
		var waiting: bool = manual_reach<=.001 and panic<=.001 and slipping<=.001 and not driver and not sim._guard_on_duty(worker) and worker.state == "idle" and worker.get("path",[]).is_empty() 			and float(worker.get("stun",0.0)) <= 0.0 and float(suit.get_meta("walk_weight",0.0)) < .07
		_miner_walk.glance(suit,waiting,animation_time,i,0.0 if animation_paused else frame_dt)
		suit.position.z = 0.0
		var breather:float=sim.exhaustion_breather_phase(worker,i)
		var hand_drill := breather<0. and _hand_drill_active(sim,miner,worker,driver)
		var hand_repair: bool = not driver and miner.visible and worker.state=="repairing" and worker.path.is_empty() and float(worker.get("stun",0.))<=0. and _repair_jobs.has(worker.target)
		var hand_hammer: bool = not driver and miner.visible and worker.state=="reinforcing" and worker.path.is_empty() and float(worker.get("stun",0.))<=0. and worker.cargo.is_empty() and _revealed(sim,worker.target) and _high(kinds.get(worker.target,""))
		var hand_shovel: bool = breather<0. and not driver and miner.visible and (worker.state=="patching_erosion" or (worker.state=="digging" and kinds.get(worker.target,"")=="rubble")) and worker.path.is_empty() and float(worker.get("stun",0.))<=0. and worker.cargo.is_empty() and _revealed(sim,worker.target)
		var drill_phase: float = sim.hand_drill_stroke(worker) if hand_drill and sim.has_method("hand_drill_stroke") else float(worker.get("progress",0.0))
		var pose_depot:Vector2i=sim.base
		if not legacy_depot_deck:
			pose_depot=sim.base+Vector2i(sim.structures[sim.base].field_store_front)
			var served:Dictionary=sim.structures.get(worker.get("field_store_receipt",sim.base),{})
			if worker.state=="hauling" and served.has("field_store_front"):
				pose_depot=Vector2i(worker.get("field_store_receipt",sim.base))+Vector2i(served.field_store_front)
		var work_pose := _miner_task_pose.sample(miner,worker,pose_depot,0.0 if animation_paused else frame_dt,
			not driver,maxf(_construction_setdown_amount(worker),manual_reach))
		_miner_task_pose.body(suit,work_pose.reach)

		if vehicle=="granite_grinder" and fleets.has(i):
			var old_pos:Vector2=miner.get_meta("walker_last_sim_position",smooth)
			miner.set_meta("walker_last_sim_position",smooth)
			var travel:=0. if changed_mount else smooth.distance_to(old_pos)
			var contacts:=_grinder_walk.pose(fleets[i],travel,frame_dt,animation_paused)
			if miner.visible and not animation_paused and worker.state!="idle":
				for _side in contacts:grinder_footfall.emit(i,walk_cell)
		elif miner.has_meta("walker_last_sim_position"):
			miner.remove_meta("walker_last_sim_position")
		if worker.get("state","") == "refinery_processing" and worker.path.is_empty():
			var to_press: Vector2 = Vector2(worker.target) - smooth
			if to_press.length_squared() > 0.01:
				miner.rotation.y = atan2(to_press.x,to_press.y)
		if worker.get("state","") in ["digging","reinforcing","repairing","training_engineer","training_driver","training_sailor","training_geologist","training_pilot","training_explosives"]:
			var to_rock: Vector2 = Vector2(worker.target) - smooth
			if to_rock.length_squared() > 0.01 and (not calibrated_foot or worker.path.is_empty()):
				miner.rotation.y = atan2(to_rock.x,to_rock.y)
				if calibrated_foot and miner.has_meta("turn_heading"):
					miner.remove_meta("turn_heading")
			if hand_drill:
				var punch := MinerDrillFX.strike_force(drill_phase)
				suit.position.z = (.013+.023*punch)*work_pose.ready
				suit.rotation.x += (.066+.045*punch)*work_pose.ready
			elif breather<0. and not driver and worker.path.is_empty() and not hand_shovel and not hand_hammer and not hand_repair:
				miner.position.y += absf(sin(worker.progress*24.0))*0.075
			elif vehicle in DRILL_RIG:
				var bit := fleets[i].find_child("Bit",true,false) as Node3D
				var bit_right := fleets[i].find_child("BitRight",true,false) as Node3D
				var spin: float = worker.progress * 96.0
				if vehicle == "small_digger":
					if bit != null: bit.rotation.x = spin
					if bit_right != null: bit_right.rotation.x = -spin
					var bit_center := fleets[i].find_child("BitCenter",true,false) as Node3D
					if bit_center != null: bit_center.rotation.x = spin
				else:
					if bit != null: bit.rotation.z = spin
					if bit_right != null: bit_right.rotation.z = -spin
		if vehicle == "small_digger":
			_animate_digger_cutters(fleets[i],worker,0.0 if animation_paused else frame_dt)
			_roll_road_wheels(fleets[i],road_travel,0.1575)
		if vehicle in ["chrome_crusher","small_laser_cutter","large_laser_cutter"]:
			_animate_chrome_crusher(fleets[i],worker,road_travel,frame_dt)
		if vehicle in ["small_digger","granite_grinder","chrome_crusher"] and miner.visible and not animation_paused:
			if _pose_rig_face(sim,i,fleets[i],worker,frame_dt):cutting_rigs[i]=true
		if vehicle == "small_truck":
			var route_active:bool=not worker.path.is_empty() and float(worker.get("stun",0.))<=0. and sim.truck_loading_remaining(worker)<=0.
			TruckMotion.pose(fleets[i],previous_heading,miner.rotation.y, road_travel,0.0 if frame_delta==0.0 else frame_dt,animation_paused,changed_mount,worker.state=="upgrading_vehicle" and worker.path.is_empty(),route_active)
			_animate_truck(fleets[i],worker,road_travel,animation_time,frame_dt)
		if vehicle == "loader_dozer":
			_animate_dozer(miner,fleets[i],worker,road_travel,frame_dt)
		if vehicle in ["hover_scout","tunnel_scout"]:
			var scout: Node3D = fleets[i]
			var moving:bool=worker.state=="direct_move" and not worker.path.is_empty() and float(worker.get("stun",0.0))<=0.0
			var liquid:bool=sim.cells.get(walk_cell,"") in ["water","lava"]
			ScoutFlightArt.pose(scout,vehicle=="tunnel_scout",moving,liquid,miner.rotation.y,frame_dt,animation_paused,float(i)*.83)

		if vehicle in ["cargo_carrier","rapid_rider"]:
			var dock:Vector2i=worker.get("ferry_dock",Vector2i(-1,-1))
			var launch:Vector2i=worker.get("ferry_home",Vector2i(-1,-1))
			if not animation_paused and horizontal.length_squared()<=.00001 and cell==launch and dock!=Vector2i(-1,-1):
				var launch_heading:=launch-dock
				miner.rotation.y=atan2(float(launch_heading.x),float(launch_heading.y))
			var hull:Node3D=fleets[i]
			var on_water:bool=sim.cells.get(walk_cell,"")=="water"
			if changed_mount:WatercraftMotion.reset_mount(hull,miner.rotation.y)
			# Speed uses the elapsed interval that produced this displacement, not the
			# shorter cosmetic pose clamp (which doubled the wash on slow displays).
			var water_dt:=clampf(frame_delta if frame_delta>=0.0 else get_process_delta_time(),.00001,.25)
			var distance:=horizontal.length() if on_water and not changed_mount else 0.0
			var speed_factor:=WatercraftMotion.pose(hull,vehicle=="cargo_carrier",distance,miner.rotation.y,water_dt,animation_paused,float(i)*.83,not worker.path.is_empty())
			if distance>.0005 and not animation_paused:
				var ship_forward:=horizontal.normalized()
				if distance>.38 and not worker.path.is_empty():
					var next:=Vector2(worker.path[0])-smooth
					if next.length_squared()>.001:ship_forward=next.normalized()
				hull.set_meta("wake_forward",ship_forward)
			if speed_factor>wake_strength and miner.visible and on_water and hull.has_meta("wake_forward"):
				var ship_forward:Vector2=hull.get_meta("wake_forward")
				wake_strength=speed_factor
				wake_ship=Vector4(smooth.x,smooth.y,ship_forward.x,ship_forward.y)
				var bounds:AABB=hull.get_meta("pick_bounds",AABB())
				wake_geometry=Vector2(maxf(.50,-bounds.position.z*hull.scale.z),clampf(bounds.size.x*hull.scale.x*.29,.22,.62))
				if vehicle=="cargo_carrier":
					var stern:=hull.find_child("WakeLeft",true,false) as Node3D
					if stern!=null:
						var wet_origin:=hull.to_local(stern.global_position)
						wake_geometry=Vector2(-wet_origin.z*hull.scale.z,absf(wet_origin.x*hull.scale.x))
			if vehicle=="rapid_rider":
				var passenger:=hull.find_child("Passenger",true,false) as Node3D
				if passenger!=null:passenger.visible=worker.get("ferry_passenger",false)

		if worker.get("recovery_rig",false):
			var beacon := miner.get_node_or_null("RecoveryBeacon") as Node3D
			if beacon == null:
				beacon = _piece(miner,Vector3(0,1.02,0),Vector3(0.13,0.22,0.13),"ffbc57","tip",true)
				beacon.name = "RecoveryBeacon"
				beacon.rotation.x = PI
			beacon.visible = worker.state == "recovery_return" and not sim.finished
		_sync_engineer(miner,suit,worker,driver)
		_sync_miner_hand(suit,worker,driver,i == selected_miner,sim,drill_phase,work_pose.ready)
		_sync_worker_cargo(i,worker,sim.truck_loading_remaining(worker) if worker.get("vehicle","")=="small_truck" else 0.)
		var free_gait := not driver and panic<=.001 and slipping<=.001 and float(work_pose.reach) < .07 and not fetching and float(suit.get_meta("walk_weight",0.0)) > .013 and _walk_hands_free(miner,suit,worker)
		if free_gait:
			_miner_walk.swing_arms(suit,foot_swing)
		if not driver:
			if hand_drill: _prepare_two_handed_drill(suit,drill_phase,work_pose.ready)
			if hand_shovel: _prepare_shovel(suit,float(worker.progress),work_pose.ready)
			if hand_hammer: _prepare_hammer(suit,float(worker.progress),work_pose.ready)
			if hand_repair: _prepare_repair(suit,worker)
			if panic>0.:_pose_bat_panic(suit,worker,panic,animation_time)
			if slipping>0.:_pose_spider_slip(suit,slipping)
			# Distance-driven gait is already smoothly weighted. A second
			# delayed blend causes arms to briefly swing with, not against, legs.
			_miner_task_pose.blend_shoulders(suit,0.0 if animation_paused else frame_dt,free_gait)
			_pose_exhaustion_breather(suit,breather if panic<=.001 and slipping<=.001 else -1.)
			_pose_rockfall_reaction(sim,suit,worker,animation_time)
			_anchor_hand_drill(miner,suit,worker,hand_drill,drill_phase,work_pose.ready)
			_anchor_shovel(sim,miner,suit,worker,hand_shovel)
			_anchor_hammer(sim,miner,suit,worker,hand_hammer)
			_anchor_repair(suit,worker,hand_repair)
			# The mesh must follow the actual, blended grips, never the pose
			# target. Keep the simulation's inventory ownership immediate.
			_reanchor_held_items(miner)
		else:
			_miner_task_pose.reset_shoulders(suit)
		if not hand_drill:_held_drill_slots.erase(i)
		var held_slot:Dictionary=_held_drill_slots.get(i,{})
		var waiting_for_strike:bool=not held_slot.is_empty() and held_slot.cell==worker.target and floori(drill_phase*MinerDrillFX.STRIKES)<=int(held_slot.slot)
		if hand_drill and not waiting_for_strike:
			_held_drill_slots.erase(i)
			if _emit_hand_drill(i,miner,suit,worker,drill_phase,frame_dt):working_drills[i]=true
		_miner_walk.idle_helmet_check(suit,waiting and worker.get("cargo","").is_empty(),miner.visible and i != selected_miner,
			i,0.0 if animation_paused else frame_dt)
		var offsets:=_miner_walk.take_contact_offsets(suit)
		var foot := _miner_walk.take_contact(suit)
		if not driver and not animation_paused and worker.state not in ["queued","arriving","teleporting","evacuated","carrier_stowed"] and miner.visible and not route_segments.is_empty():
			# The final contact uses the visible posed sole, including depot
			# steel and rubble support. Earlier plants in the same slow frame
			# follow the actual physical path rather than the last tile.
			for j in offsets.size():
				var contact_at:=foot if j==offsets.size()-1 and foot.is_finite() else _foot_route_point(route_segments,offsets[j])
				var contact_cell:=Vector2i(roundi(contact_at.x),roundi(contact_at.z))
				foot_contacts.append({"at":contact_at,"suit":suit,"cell":contact_cell if j<offsets.size()-1 else cell})
	_sync_support_service(sim)
	_sync_rock_miner_tosses(sim)
	_sync_freezer_pulses(sim)
	if not legacy_depot_deck and _depot_receipt.needs_frame():_depot_receipt.reset()
	if _depot_receipt.needs_frame():
		var depot: Node3D = buildings.get(sim.base,{}).get("node")
		var intake: MeshInstance3D
		if depot != null and depot.get_child_count() > 0 and _revealed(sim,sim.base):
			intake = depot.get_child(0) as MeshInstance3D
		_depot_receipt.update(intake,0.0 if animation_paused else frame_dt)
	for at:Vector2i in _field_store_receipts.keys():
		var lamp=_field_store_receipts[at];var station:Node3D=buildings.get(at,{}).get("node")
		if not lamp.needs_frame() or not is_instance_valid(station) or not _revealed(sim,at):
			lamp.reset();_field_store_receipts.erase(at);continue
		var intake:=station.get_child(0) as MeshInstance3D if station.get_child_count()>0 else null
		lamp.update(intake,0.0 if animation_paused else frame_dt)

	_miner_drill_fx.retain(working_drills)
	_rig_cuttings.retain(cutting_rigs)
	_sync_land_vehicle_arrivals(sim,animation_time)
	_sync_empty_arrivals(sim,animation_time)
	_sync_building_departures(animation_time)
	_sync_departure_shimmers(animation_time)
	_sync_mining_visuals(animation_time)
	if sim.finished or sim.failed:_clear_field_impulses()
	else:_sync_field_impulses(animation_time)
	_sync_workshop_hoists(sim)
	_sync_fence_spans(sim)
	for c in buildings:
		var entry:Dictionary=buildings[c]
		if entry.get("full_power",false) and is_instance_valid(entry.mechanism):
			entry.mechanism.pose(animation_time,bool(entry.powered))
		elif is_instance_valid(entry.mechanism) and entry.mechanism.has_method("checkpoint"):
			entry.mechanism.pose(_industrial_motion_time(sim))
		elif entry.kind=="geological_center":
			entry.node.get_node("GeologicalCenter/RadarDrive").pose(animation_time,c)
		elif entry.kind=="super_teleport" and entry.powered:
			var ring:Node3D=entry.node.get_node_or_null("SuperTeleport/TransitRing")
			if ring!=null:ring.pose(animation_time,c)
		elif entry.kind=="energy_fence" and entry.powered:
			var arc:Node3D=entry.node.get_child(0).get_node_or_null("Arc")
			if arc!=null:arc.pose(animation_time,c)
	_sync_carrier_decks(sim)
	if not animation_paused: _sync_water_wake(wake_ship,wake_strength,frame_dt,wake_geometry)
	_apply_view()
	_sync_crew_vitals(sim)
	for contact in foot_contacts:
		_emit_miner_footfall(sim,contact.at,contact.suit,contact.cell)
	_sync_vehicle_selector()
	_sync_structure_selector()
	_sync_terrain_selector()
	_sync_miner_orders(sim)
	_sync_collapse(sim)
	_sync_ceiling(sim)
	_sync_reinforcement_warning(sim)
	_sync_survey_seam()

func _clear_crew_vitals() -> void:
	for plate in _crew_vitals.values():
		plate.hide()
		plate.queue_free()
	_crew_vitals.clear()

func _vital_material(hex: String) -> Material:
	var key := "vital_"+hex
	if not mats.has(key):
		var flat := StandardMaterial3D.new()
		flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flat.albedo_color = Color(hex)
		mats[key] = flat
	return mats[key]

func _vital_piece(parent: Node3D, at: Vector3, dims: Vector3, hex: String) -> MeshInstance3D:
	var piece := _piece(parent,at,dims,hex)
	piece.material_override = _vital_material(hex)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece

func set_crew_action_icons(icons:Dictionary)->void:
	_crew_action_icons=icons

func _crew_cargo_icon(kind:String)->String:
	match kind:
		"crystal","discharged":return "crew_crystal"
		"ore":return "crew_ore"
		"stud":return "crew_stud"
	return "collect"

# Actual state and carried materials, not an idle animation guess. This
# is optional field information and cannot create work or reveal terrain.
func _crew_action_key(sim,w:Dictionary,index:=-1)->String:
	var state:String=w.state
	if float(w.get("stun",0.))>0.:return "crew_alert"
	if sim.exhaustion_breather_phase(w,index)>=0.:return "support_station"
	if state=="recharging":return "power_station"
	var cargo:String=w.get("cargo","")
	if cargo in ["ore","crystal","stud","discharged"]:return _crew_cargo_icon(cargo)
	if state in ["collecting","hauling","cargo_waiting"]:return _crew_cargo_icon(w.get("pile_kind",""))
	if state in ["collect_quarry_kit","return_quarry_kit"]:return "tool_store"
	if state=="carry_quarry_kit":return "dynamite"
	if state in ["moving","digging","blasting"]:
		if sim.blast_cells.has(w.target) or state=="blasting":return "dynamite"
		return "crew_shovel" if sim.cells.get(w.target,"")=="rubble" else "dig"
	if state=="reinforcing":return "reinforce"
	if state=="repairing":return "crew_spanner"
	if state=="fetching_tool":
		match w.get("tool_pending",""):
			"drill":return "dig"
			"shovel":return "crew_shovel"
			"hammer":return "reinforce"
			"spanner":return "crew_spanner"
			"freezer":return "crew_freezer"
			"pusher":return "crew_pusher"
			"light_guard":return "crew_light_guard"
		return "tool_store"
	if state.begins_with("training_"):return "upgrade"
	if state=="upgrading_belt":return "upgrade"
	if state=="feeding":return "support_station"
	if state.begins_with("refinery_") or state.begins_with("auto_refine_"):return "ore_refinery"
	if state.begins_with("supply_"):return "tool_store"
	if state.begins_with("sonic_"):return "sonic_repellent"
	if state in ["boarding_parked","boarding","launching","recovering","recovery_return"]:return "vehicle"
	if state in ["fuel_deliver","battery_pickup","recharge_deliver","recharge_return","spent_pickup","spent_return"]:return "power_station"
	if state in ["direct_move","rider_manual_move"]:return "crew_walk"
	if sim._guard_on_duty(w):return "crew_alert"
	if sim.food_enabled and float(w.get("nutrition",1.))<=.18:return "support_station"
	return "crew_idle" if state=="idle" else ""

func _make_crew_vitals() -> Node3D:
	var plate := Node3D.new()
	plate.name = "CrewVitals"
	add_child(plate)
	var shield := Node3D.new()
	shield.name = "Shield"
	plate.add_child(shield)
	_vital_piece(shield,Vector3.ZERO,Vector3(.34,.068,.011),"283840")
	var fill := _vital_piece(shield,Vector3(0,0,.009),Vector3(.30,.032,.011),"9befac")
	fill.name = "Charge"
	var food := Node3D.new()
	food.name = "Food"
	plate.add_child(food)
	_vital_piece(food,Vector3.ZERO,Vector3(.30,.100,.011),"283840")
	for j in 3:
		var x := (j-1)*.085
		var slice := Node3D.new()
		slice.name = "Piece%d"%j
		slice.position.x = x
		food.add_child(slice)
		_vital_piece(slice,Vector3(0,.026,.008),Vector3(.070,.018,.010),"eab36b")
		_vital_piece(slice,Vector3(0,.003,.008),Vector3(.074,.022,.010),"8dba51")
		_vital_piece(slice,Vector3(0,-.021,.008),Vector3(.069,.018,.010),"d58f4e")
	var action:=Node3D.new()
	action.name="Action"
	plate.add_child(action)
	_vital_piece(action,Vector3(0,0,-.009),Vector3(.29,.29,.012),"283840")
	var sprite:=Sprite3D.new()
	sprite.name="Glyph"
	sprite.pixel_size=.0041
	sprite.position.z=.006
	sprite.shaded=false
	sprite.no_depth_test=false
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	action.add_child(sprite)
	return plate

func _sync_crew_vitals(sim) -> void:
	if not crew_vitals_enabled or view_mode != "top" or sim.finished or sim.failed:
		if not _crew_vitals.is_empty():
			_clear_crew_vitals()
		return
	for i in mini(miners.size(),sim.workers.size()):
		var worker: Dictionary = sim.workers[i]
		var miner := miners[i]
		var alive: bool = (miner.is_visible_in_tree() and worker.vehicle.is_empty() and not _stowed(i)
			and worker.state not in ["evacuated","arriving","teleporting","carrier_stowed"]
			and _revealed(sim,worker.cell))
		var point := miner.global_position + Vector3.UP*.94
		var drawable := alive and cam.is_position_in_frustum(point)
		var plate := _crew_vitals.get(i) as Node3D
		if not drawable:
			if is_instance_valid(plate): plate.hide()
			continue
		if not is_instance_valid(plate):
			plate = _make_crew_vitals()
			_crew_vitals[i] = plate
		plate.show()
		# Ordinary 3D depth testing prevents a marker showing through rock.
		plate.global_transform = Transform3D(cam.global_basis.orthonormalized(),point)
		var shield := plate.get_node("Shield") as Node3D
		shield.visible = sim.shield_enabled
		shield.position.y = .056 if sim.food_enabled else 0.0
		if shield.visible:
			var ratio := clampf(float(sim.worker_shield(i))*.01,0.0,1.0)
			var charge := shield.get_node("Charge") as MeshInstance3D
			charge.visible = ratio>0.0
			charge.scale.x = .30*maxf(ratio,.001)
			charge.position.x = -.15+.15*ratio
			charge.material_override = _vital_material("ff6c66" if ratio<=.25 else "e5b15f" if ratio<=.60 else "9befac")
		var food := plate.get_node("Food") as Node3D
		food.visible = sim.food_enabled
		food.position.y = -.050 if sim.shield_enabled else 0.0
		if food.visible:
			var pieces := ceili(clampf(float(worker.get("nutrition",1.0)),0.0,1.0)*3.0)
			for j in 3:
				food.get_node("Piece%d"%j).visible = j<pieces
		var action:=plate.get_node("Action") as Node3D
		var token:=_crew_action_key(sim,worker,i)
		action.visible=_crew_action_icons.has(token)
		action.position.y=.26 if sim.shield_enabled and sim.food_enabled else (.22 if sim.shield_enabled or sim.food_enabled else 0.)
		var glyph:=action.get_node("Glyph") as Sprite3D
		if action.visible:
			var tex:Texture2D=_crew_action_icons[token]
			if glyph.texture!=tex:glyph.texture=tex
			glyph.modulate=Color(1,1,1,.65 if token=="crew_idle" else 1.)
		action.set_meta("task",token)

func _emit_miner_footfall(sim, at: Vector3, suit: Node3D, center_cell: Vector2i) -> void:
	if not cam.is_inside_tree() or not suit.is_visible_in_tree() or not cam.is_position_in_frustum(at+Vector3.UP*.035):
		return
	var cell := Vector2i(roundi(at.x),roundi(at.z))
	var terrain_kind: String = kinds.get(cell,"")
	if terrain_kind not in ["floor","base","rubble"] or not _revealed(sim,cell):
		cell = center_cell
		terrain_kind = kinds.get(cell,"")
		if terrain_kind not in ["floor","base","rubble"] or not _revealed(sim,cell):
			return
	# The material under the landing boot, not the mission alone, owns the cue.
	# Broken ice on a former power path is debris; an intact deck stays metal.
	var kind := "ground"
	if terrain_kind == "rubble":
		kind = "ice_rubble" if _frozen_geology else "rubble"
	elif sim.roads.has(cell) or _sole_on_tool_store_deck(sim,at):
		kind = "road"
	elif _frozen_geology and terrain_kind == "floor":
		kind = "frost"
	miner_footfall.emit(cell,kind)

## World-space contact on the raised front (+Z) receiving deck. A boot on the
## dirt approach, even if it rounds to the very same base cell, is not on steel.
func _sole_on_tool_store_deck(sim, at:Vector3)->bool:
	var p:=at-Vector3(sim.base.x,0,sim.base.y)
	return p.y>=.12 and p.y<=.42 and absf(p.x)<=.489 and p.z>=.12 and p.z<=.489 and sim.structures.get(sim.base,{}).get("kind","")=="tool_store"

func _animate_dozer(miner: Node3D, rig: Node3D, worker: Dictionary, travel: float, dt: float) -> void:
	if animation_paused: return
	var scooping: bool = worker.state == "dozer_clearing" and worker.path.is_empty() and Vector2(worker.cell-worker.target).length()<=1.01 and float(worker.get("stun",0.0))<=0.0
	if scooping:
		var toward: Vector2 = Vector2(worker.target)-Vector2(worker.pos)
		if toward.length_squared() > 0.001:
			miner.rotation.y = rotate_toward(miner.rotation.y,atan2(toward.x,toward.y),7.6*dt)
	EarthmoverMotion.scoop_pose(rig,float(worker.progress),scooping,dt,false)
	var socket:=rig.find_child("Cargo",true,false) as Node3D
	if socket!=null:
		var heap:=socket.get_node_or_null("ScoopRubble") as Node3D
		if heap==null and scooping:
			var geo:="ice" if _frozen_geology else "lava" if _volcanic_geology else "wall"
			heap=_collapse_art.bucket_rubble(geo)
			socket.add_child(heap)
		if heap!=null:
			var p:=float(worker.progress)
			var amount:=smoothstep(.19,.42,p)*(1.0-smoothstep(.72,.93,p)) if scooping else 0.0
			heap.visible=amount>.05
			heap.scale=Vector3.ONE*maxf(.01,amount)
	_roll_road_wheels(rig,travel,.239)
	var kit:=rig.get_node_or_null("DozerEngineKit") as MeshInstance3D
	if kit!=null and kit.visible:
		var target_rpm:=26.0 if travel>.0002 and not scooping else 0.0
		var old:=float(kit.get_meta("rpm",0.0))
		var rate:=6.0
		var rpm:=target_rpm+(old-target_rpm)*exp(-rate*dt)
		if rpm<.01:rpm=0.0
		kit.set_meta("rpm",rpm)
		var arc:=target_rpm*dt+(old-target_rpm)*(1.0-exp(-rate*dt))/rate
		for j in 4:
			kit.get_node("DozerFan%d"%j).rotate_z(arc)

func _sync_water_wake(ship: Vector4, strength: float, dt: float, geometry:Vector2) -> void:
	if strength > 0.0:
		_wake_ship = ship
		_wake_geometry=geometry
	var before := _wake_strength
	_wake_strength = move_toward(_wake_strength,strength,dt*(8.0 if strength > _wake_strength else 2.8))
	if before == 0.0 and _wake_strength == 0.0:
		return
	for mat in _water_materials.values():
		mat.set_shader_parameter("wake_ship",_wake_ship)
		mat.set_shader_parameter("wake_geometry",_wake_geometry)
		mat.set_shader_parameter("wake_strength",_wake_strength)

# Purple exhausted crystals belong to the actual Tool Store, not a hovering
# HUD marker or loose collectible. The cabinet shows a bounded sample; the
# HUD retains the exact stock count even above the six physical sockets.
func _sync_depleted_stock(sim)->void:
	var depot:Node3D=buildings.get(sim.base,{}).get("node")
	if depot==null or not _revealed(sim,sim.base) or sim.structures.get(sim.base,{}).get("kind","")!="tool_store":return
	var display:=depot.get_node_or_null("DepletedCrystalStock") as Node3D
	var count:int=sim.discharged_crystals
	if count<=0:
		if display!=null:
			depot.remove_child(display)
			display.queue_free()
		return
	if display==null:
		display=Node3D.new()
		display.name="DepletedCrystalStock"
		depot.add_child(display)
		# Existing right-side cabinet strut tops out at y=.53. The bracket
		# raises its tray clear of nearby switchgear and the miners' intake.
		var steel:=StandardMaterial3D.new()
		steel.albedo_color=Color("#35484a")
		steel.metallic=.55
		steel.roughness=.68
		var amber:=StandardMaterial3D.new()
		amber.albedo_color=Color("#ad8050")
		amber.metallic=.30
		amber.roughness=.67
		_stock_box(display,"CabinetBracket",Vector3(.335,.569,.161),Vector3(.032,.077,.152),steel)
		_stock_box(display,"Tray",Vector3(.335,.613,.161),Vector3(.214,.018,.260),steel)
		for edge in [-1,1]:
			_stock_box(display,"SideRim",Vector3(.335+edge*.100,.630,.161),Vector3(.014,.025,.260),amber)
			_stock_box(display,"EndRim",Vector3(.335,.630,.161+edge*.123),Vector3(.200,.025,.014),steel)
		for i in 6:
			var crystal:=_recharge_art.create_crystal(true)
			crystal.name="Spent_%d"%i
			crystal.scale=Vector3.ONE*.62
			crystal.position=Vector3(.286+float(i%2)*.098,.628,.080+float(i/2)*.081)
			crystal.rotation.y=PI*float(i%2)
			display.add_child(crystal)
	if int(display.get_meta("stock_count",-1))==count:return
	display.set_meta("stock_count",count)
	for i in 6:
		display.get_node("Spent_%d"%i).visible=i<mini(6,count)

func _stock_box(root:Node3D,label:String,at:Vector3,extent:Vector3,material:Material)->void:
	var block:=MeshInstance3D.new()
	block.name=label
	var mesh:=BoxMesh.new();mesh.size=extent
	block.mesh=mesh
	block.material_override=material
	block.position=at
	root.add_child(block)

func _sync_exposed_slug_holes(sim)->void:
	var sites:Array=[]
	if "resource_priority" in sim and sim.resource_priority.has("basics_exposed_holes"):
		for c in sim.stock_slug.get("dens",[]):
			if sim.exposed_slug_hole(c):sites.append(c)
	for c in _slug_holes.keys():
		if c not in sites:
			_slug_holes[c].queue_free();_slug_holes.erase(c)
	for c in sites:
		if _slug_holes.has(c):continue
		var pit:=_slug_hole_art.create(c);pit.position=Vector3(c.x,0,c.y)
		add_child(pit);_slug_holes[c]=pit

func _sync_recharge_seams(sim) -> void:
	var locations: Array = sim.recharge_cells if "battery_mode" in sim and sim.battery_mode else []
	for c in _recharge_nodes.keys():
		if c not in locations or not _revealed(sim,c):
			_recharge_nodes[c].queue_free()
			_recharge_nodes.erase(c)
	if locations.is_empty(): return
	var charging := {}
	for w in sim.workers:
		if w.state == "recharging" and w.path.is_empty() and _revealed(sim,w.target):
			charging[w.target] = float(w.progress)
	for c in locations:
		if not _revealed(sim,c): continue
		if not _recharge_nodes.has(c):
			var marker := _recharge_art.create_seam()
			add_child(marker)
			marker.position = Vector3(c.x,0,c.y)
			_recharge_nodes[c] = marker
		var seam: Node3D = _recharge_nodes[c]
		var cradle := seam.get_node_or_null("Cradle") as Node3D
		if cradle == null: continue
		var socket_gem := cradle.get_node_or_null("ChargingSample") as Node3D
		if not charging.has(c):
			if socket_gem != null: socket_gem.hide()
			continue
		var depleted := float(charging[c]) < 0.69
		if socket_gem == null or bool(socket_gem.get_meta("depleted",true)) != depleted:
			if socket_gem != null:
				cradle.remove_child(socket_gem)
				socket_gem.queue_free()
			socket_gem = _recharge_art.create_crystal(depleted)
			socket_gem.name = "ChargingSample"
			socket_gem.set_meta("depleted",depleted)
			cradle.add_child(socket_gem)
		socket_gem.rotation.y = float(charging[c])*TAU*0.52
		socket_gem.show()

func _sync_vehicle_selector() -> void:
	var rig: Node3D = null if _stowed(selected_vehicle) else fleets.get(selected_vehicle) as Node3D
	if not is_instance_valid(rig) or not rig.is_visible_in_tree():
		rig = parked.get(selected_parked_vehicle) as Node3D
	if not is_instance_valid(rig) or not rig.is_visible_in_tree() or view_mode != "top":
		if is_instance_valid(_vehicle_selector): _vehicle_selector.hide()
		return
	if not is_instance_valid(_vehicle_selector): _vehicle_selector = _frame("7ef3cf")
	var bounds: AABB = rig.get_meta("pick_bounds", AABB())
	var p := rig.to_global(bounds.get_center())
	var span := bounds.size * rig.scale
	_vehicle_selector.position = Vector3(p.x,0.07,p.z)
	_vehicle_selector.rotation.y = rig.global_rotation.y
	_vehicle_selector.scale = Vector3(span.x + 0.18,1.0,span.z + 0.15)
	_vehicle_selector.show()

func set_terrain_selection(cell:Vector2i)->void:
	selected_terrain=cell
	_sync_terrain_selector()

func _sync_terrain_selector()->void:
	if view_mode!="top" or last_sim==null or not kinds.has(selected_terrain) or not _revealed(last_sim,selected_terrain):
		if is_instance_valid(_terrain_selector):_terrain_selector.hide()
		return
	if not is_instance_valid(_terrain_selector):
		_terrain_selector=_frame("79bfff")
		_terrain_selector.name="TerrainCardSelection"
	_terrain_selector.position=Vector3(selected_terrain.x,_marker_height(selected_terrain)+.015,selected_terrain.y)
	_terrain_selector.show()

func _sync_structure_selector() -> void:
	if view_mode != "top" or (not buildings.has(selected_structure) and not roads.has(selected_structure)):
		if is_instance_valid(_structure_selector): _structure_selector.hide()
		return
	if not is_instance_valid(_structure_selector):
		_structure_selector = _frame("7ef3cf")
		_structure_selector.name = "BuildingSelection"
	_structure_selector.position = Vector3(selected_structure.x,.11 if roads.has(selected_structure) else .060,selected_structure.y)
	_structure_selector.scale = Vector3(1.13,1.0,1.13)
	_structure_selector.show()

func _sync_miner_orders(sim) -> void:
	for i in crew_box_indices:
		if i >= miners.size() or not miners[i].is_visible_in_tree() or view_mode != "top":
			if _crew_box_frames.has(i): _crew_box_frames[i].hide()
			continue
		if not _crew_box_frames.has(i):
			var mark := _frame("89ebc8")
			mark.scale = Vector3(0.61,1.0,0.61)
			_crew_box_frames[i] = mark
		var agent := miners[i]
		var mark: Node3D = _crew_box_frames[i]
		mark.position = Vector3(agent.position.x,0.049,agent.position.z)
		mark.show()
	var draw_selection := selected_miner >= 0 and selected_miner < miners.size() and miners[selected_miner].is_visible_in_tree() and view_mode == "top"
	var moving := false
	var count := 0
	if draw_selection:
		var agent := miners[selected_miner]
		if not is_instance_valid(_miner_selector):
			_miner_selector = _frame("7ef3cf")
			_miner_selector.scale = Vector3(0.61,1.0,0.61)
		_miner_selector.position = Vector3(agent.position.x,0.049,agent.position.z)
		_miner_selector.show()
	elif is_instance_valid(_miner_selector):
		_miner_selector.hide()
	var show_scout_route: bool = _command_vehicle_selected() and fleets[selected_vehicle].is_visible_in_tree() and view_mode == "top"
	if draw_selection or show_scout_route:
		var worker: Dictionary = sim.workers[selected_miner if draw_selection else selected_vehicle]
		var endpoint: Vector2i = worker.target
		var has_order: bool = worker.state in ["direct_move","dozer_clearing","rider_manual_move"]
		if draw_selection and worker.state == "collecting" and worker.get("personal_pickup",false):
			endpoint = worker.pile_cell
			has_order = sim.piles.has(endpoint)
		if has_order and _revealed(sim,endpoint):
			moving = true
			if not is_instance_valid(_movement_target):
				_movement_target = _frame("7ef3cf")
				_movement_target.scale = Vector3(0.42,1.0,0.42)
			_movement_target.position = Vector3(endpoint.x,maxf(0.067,_marker_height(endpoint)),endpoint.y)
			_movement_target.show()
			for c in worker.path:
				if count >= 12: break
				if not _revealed(sim,c): break
				if count == _movement_marks.size():
					_movement_marks.append(_piece(self,Vector3.ZERO,Vector3(0.065,0.02,0.065),"78dfc5","hex",true))
				var dot := _movement_marks[count]
				dot.position = Vector3(c.x,maxf(0.055,_marker_height(c)),c.y)
				dot.show()
				count += 1
	if not moving and is_instance_valid(_movement_target):
		_movement_target.hide()
	for i in range(count,_movement_marks.size()):
		_movement_marks[i].hide()
	var display_only := lesson_display_cell != Vector2i(-1,-1)
	var lesson_goal: Vector2i = sim.get("move_goal_cell") if "move_goal_cell" in sim else Vector2i(-1,-1)
	if display_only:
		lesson_goal = lesson_display_cell
	if not sim.cells.has(lesson_goal) or not _revealed(sim,lesson_goal) or sim.finished or (not display_only and bool(sim.get("move_goal_reached"))):
		if is_instance_valid(_lesson_beacon): _lesson_beacon.hide()
		if is_instance_valid(_lesson_arrow): _lesson_arrow.hide()
		return
	if not is_instance_valid(_lesson_beacon):
		_lesson_beacon = _frame("ffd36c")
		_lesson_beacon.scale = Vector3(0.76,1.0,0.76)
		_piece(_lesson_beacon,Vector3(0,0.04,0),Vector3(0.16,0.04,0.16),"e6b863","hex",true)
	_lesson_beacon.position = Vector3(lesson_goal.x,0.069,lesson_goal.y)
	_lesson_beacon.show()
	# A ground ring lies under a depot roof or wall. For these training targets the
	# downward arrow stays just above the actual surveyed object. No hitbox.
	var elevated:bool=display_only and (field_tools_lesson or not sim.vehicle_lesson().is_empty() or (sim.strict_explosives_training and sim.base==Vector2i(2,3))) and (buildings.has(lesson_goal) or parked.has(lesson_goal) or _high(kinds.get(lesson_goal,"")) or (field_tools_lesson and kinds.get(lesson_goal,"")=="rubble"))
	if elevated:
		if not is_instance_valid(_lesson_arrow):
			_lesson_arrow=Label3D.new();_lesson_arrow.text="▼";_lesson_arrow.font_size=42;_lesson_arrow.outline_size=8
			_lesson_arrow.pixel_size=.007;_lesson_arrow.modulate=Color("ffd866");_lesson_arrow.outline_modulate=Color("422b0d")
			_lesson_arrow.billboard=BaseMaterial3D.BILLBOARD_ENABLED;add_child(_lesson_arrow)
		var height:float=_wall_height(lesson_goal) if _high(kinds.get(lesson_goal,"")) or kinds.get(lesson_goal,"")=="rubble" else 0.
		if buildings.has(lesson_goal):height=maxf(height,buildings[lesson_goal].bounds.end.y)
		if parked.has(lesson_goal):height=maxf(height,parked[lesson_goal].get_meta("pick_bounds",AABB()).end.y)
		_lesson_arrow.position=Vector3(lesson_goal.x,height+.38,lesson_goal.y)
		_lesson_arrow.show()
	elif is_instance_valid(_lesson_arrow):_lesson_arrow.hide()

func _sync_engineer(miner: Node3D, suit: Node3D, worker: Dictionary, in_vehicle: bool) -> void:
	var engineer := bool(worker.get("engineer",false))
	var driver := bool(worker.get("driver",false))
	var sailor := bool(worker.get("sailor",false))
	var geologist := bool(worker.get("geologist",false))
	var pilot := bool(worker.get("pilot",false))
	var badge := miner.get_node_or_null("EngineerBadge") as Node3D
	if engineer and not (driver or sailor or geologist or pilot) and badge == null:
		badge = _engineer_mark.badge()
		miner.add_child(badge)
	if badge != null:
		badge.visible = engineer and not (driver or sailor or geologist or pilot or in_vehicle)
	var certifications := miner.get_node_or_null("QualificationBadge") as MeshInstance3D
	if (driver or sailor or geologist or pilot) and certifications == null:
		certifications = _engineer_mark.qualification_badge()
		miner.add_child(certifications)
	if certifications != null:
		_engineer_mark.set_roles(certifications,engineer,driver,sailor,geologist,pilot)
		certifications.visible = not in_vehicle and (driver or sailor or geologist or pilot)
	if in_vehicle:
		return
	var arm := suit.get_node_or_null("ArmRight") as Node3D
	if arm == null:
		return
	var grip := arm.get_node_or_null("GripRight") as Node3D
	var working: bool = worker.state in ["repairing","training_engineer"] and worker.path.is_empty()
	var pickup:bool=worker.state=="fetching_tool" and worker.get("tool_pending")=="spanner" and worker.cell==worker.target and worker.path.is_empty() and float(worker.progress)>=.42 and float(worker.get("stun",0.0))<=0.0
	if grip != null:
		var wrench := grip.get_node_or_null("RepairTool") as Node3D
		if (working or pickup) and wrench == null:
			wrench = _engineer_mark.repair_tool()
			wrench.name = "RepairTool"
			grip.add_child(wrench)
		if wrench != null:
			wrench.visible = working or pickup
	var stroke := -0.75 + sin(float(worker.progress)*TAU*4.0)*0.22 if working else 0.0
	if worker.state in ["refinery_processing","auto_refine_cast"] and worker.path.is_empty():
		stroke = -0.55 + sin(float(worker.progress)*TAU*2.0)*0.13
	if worker.state in ["training_driver","training_sailor","training_geologist","training_pilot","training_explosives","upgrading_belt"] and worker.path.is_empty():
		stroke = -0.46 + sin(float(worker.progress)*TAU*1.6)*0.20
	arm.rotation.x = stroke

func _clear_rockfall_reaction(suit: Node3D) -> void:
	if not suit.has_meta("rockfall_arm_rest"):return
	var rest: Array=suit.get_meta("rockfall_arm_rest")
	for i in 2:
		var arm := suit.get_node_or_null("ArmLeft" if i==0 else "ArmRight") as Node3D
		if arm!=null:arm.rotation=rest[i]
	suit.remove_meta("rockfall_arm_rest")

func _pose_rockfall_reaction(sim, suit: Node3D, worker: Dictionary, clock: float) -> void:
	# Only the real nearby debris stun can initiate this presentation.
	# No extra movement, stun, damage, or dropped resource is introduced.
	if float(worker.get("stun",0.))>0.:
		for burst in _collapse_bursts:
			if burst.node.get_meta("motion").mode!="slide" or Vector2i(worker.cell).distance_squared_to(burst.cell)>1:continue
			if clock-float(burst.start)<.45:suit.set_meta("rockfall_react_start",float(burst.start))
	var start := float(suit.get_meta("rockfall_react_start",-100.))
	var age := clock-start
	if age<0. or age>.78:
		suit.remove_meta("rockfall_react_start")
		suit.set_meta("rockfall_react_amount",0.)
		return
	var amount := smoothstep(-.02,.12,age)*(1.-smoothstep(.38,.78,age))
	suit.set_meta("rockfall_react_amount",amount)
	# A full LEGO hinge crouch with legs still planted, shoulder shield gesture.
	suit.rotation.x+=.45*amount
	suit.rotation.z+=.13*amount
	suit.position.y-=.042*amount
	if not str(worker.get("cargo","")).is_empty():return
	var left := suit.get_node_or_null("ArmLeft") as Node3D
	var right := suit.get_node_or_null("ArmRight") as Node3D
	if left==null or right==null:return
	suit.set_meta("rockfall_arm_rest",[left.rotation,right.rotation])
	left.rotation.x=lerpf(left.rotation.x,-1.62,amount)
	right.rotation.x=lerpf(right.rotation.x,-1.32,amount)
	left.rotation.z=lerpf(left.rotation.z,-.26,amount)
	right.rotation.z=lerpf(right.rotation.z,.26,amount)

func _walk_hands_free(miner: Node3D, suit: Node3D, worker: Dictionary) -> bool:
	# The detailed work and cargo poses own the arms while on task.
	if not worker.get("cargo","").is_empty():
		return false
	if worker.path.is_empty() and worker.state in ["digging","reinforcing","repairing","feeding","refinery_processing","auto_refine_cast",
			"training_engineer","training_driver","training_sailor","training_geologist","training_pilot","training_explosives","upgrading_belt"]:
		return false
	var meal := miner.get_node_or_null("Meal") as Node3D
	if meal != null and meal.visible:
		return false
	var grip := suit.get_node_or_null("ArmRight/GripRight")
	if grip != null:
		for part in grip.get_children():
			if part is Node3D and part.visible and part.name in ["DrillTool","HammerTool","ShovelTool","RepairTool","FreezerTool","PusherTool","LightGuardTool"]:
				return false
	return true

func _selected_driller_is_held(sim,index:int)->bool:
	return sim.has_method("is_selected_driller_held") and sim.is_selected_driller_held(index)

func _pose_held_driller(sim,index:int,miner:Node3D,suit:Node3D,worker:Dictionary)->void:
	# A stationary worker at a reserved face keeps the drill in hand, but in
	# its normal passive carrying grip. No body bob, striker or contact flash.
	# This branch owns only this presentation node; the simulation job remains
	# `digging` and all other workers, cave motion and camera keep their clocks.
	var toward:=Vector2(worker.target-worker.cell)
	if toward.length_squared()>0.0:miner.rotation.y=atan2(toward.x,toward.y)
	if miner.has_meta("turn_heading"):miner.remove_meta("turn_heading")
	_miner_walk.clear_idle_helmet_pose(suit)
	_clear_rockfall_reaction(suit)
	_miner_walk.pose(suit,0.0,0.0,false,true)
	suit.position.z=0.0
	for part:String in ["Head","HardHat"]:
		var node:=suit.get_node_or_null(part) as Node3D
		if node!=null:node.rotation.x=0.0;node.rotation.y=0.0
	_miner_task_pose.sample(miner,worker,sim.base,0.0,false,0.0)
	_miner_task_pose.reset_shoulders(suit)
	_sync_engineer(miner,suit,worker,false)
	_sync_miner_hand(suit,worker,false,true,sim,0.0,1.0,true)
	_sync_worker_cargo(index,worker)
	_anchor_hand_drill(miner,suit,worker,false,0.0,1.0)
	_miner_walk.idle_helmet_check(suit,false,false,index,0.0)
	_miner_drill_fx.stop(index)
	_held_drill_slots[index]={"cell":worker.target,"slot":floori(sim.hand_drill_stroke(worker)*MinerDrillFX.STRIKES)}

func _hand_drill_active(sim, miner: Node3D, worker: Dictionary, mounted: bool) -> bool:
	return not mounted and miner.visible and worker.state == "digging" and worker.path.is_empty() and float(worker.get("stun",0.))<=0. \
		and worker.cargo.is_empty() and _revealed(sim,worker.target) and _high(kinds.get(worker.target,""))

func _emit_hand_drill(index: int, miner: Node3D, suit: Node3D, worker: Dictionary, drill_phase: float, dt: float) -> bool:
	var bit := suit.get_node_or_null("ArmRight/GripRight/DrillTool") as Node3D
	if bit == null or not bit.visible:
		return false
	var cell: Vector2i = worker.target
	var compared := Vector2(miner.position.x-cell.x,miner.position.z-cell.y)
	if compared.length_squared() < .02:
		return false
	var push := Vector3(signf(compared.x),0,0) if absf(compared.x) > absf(compared.y) else Vector3(0,0,signf(compared.y))
	var tangent := push.cross(Vector3.UP)
	var center := Vector3(cell.x,0,cell.y)+push*.515
	var striker := bit.get_node_or_null("Striker") as Node3D
	var tip := striker.to_global(MinerToolArt.DRILL_TIP) if striker != null else bit.to_global(MinerToolArt.DRILL_TIP)
	var impact := center+Vector3.UP*clampf(tip.y,.22,.62)+tangent*clampf((tip-center).dot(tangent),-.29,.29)
	var rock: String = kinds.get(cell,"")
	# Ore and crystal host faces retain their own unfrozen rock material.
	var frozen_face := _frozen_geology and rock in ["dirt","wall","hard","hard_rock","solid","solid_rock"]
	_miner_drill_fx.sync(self,index,cell,rock,impact,push,drill_phase,dt,cam.global_basis,frozen_face)
	return true

func _prepare_two_handed_drill(suit: Node3D, phase: float, readiness: float) -> void:
	var left := suit.get_node_or_null("ArmLeft") as Node3D
	var right := suit.get_node_or_null("ArmRight") as Node3D
	if left == null or right == null: return
	var punch := MinerDrillFX.strike_force(phase)
	# Symmetric shoulders carry the load; the body lean/recoil is already
	# driven by the actual hand drill progress. Hinge angles are authored.
	for arm in [left,right]:
		arm.rotation.x=(-.85-.15*punch)*readiness
		arm.rotation.z=-signf(arm.position.x)*.18*readiness

func _anchor_hand_drill(miner: Node3D,suit: Node3D,worker: Dictionary,active: bool,phase: float,readiness: float) -> void:
	var left := suit.get_node_or_null("ArmLeft/GripLeft") as Node3D
	var right := suit.get_node_or_null("ArmRight/GripRight") as Node3D
	if left==null or right==null:return
	var tool := right.get_node_or_null("DrillTool") as Node3D
	if tool==null or not tool.visible:return
	var bit := tool.get_node_or_null("Striker") as Node3D
	if not active:
		tool.scale=Vector3.ONE
		tool.rotation_degrees=Vector3(-8,-8,0)
		tool.position=MinerToolArt.HOLD-tool.basis*Vector3(MinerToolArt.DRILL_GRIP_HALF,0,0)
		if bit!=null:bit.position.z=0.0
		return
	# The rigid housing is carried between the actual, blended grips. The
	# transverse handle follows their spacing (minifigure hinge geometry).
	var a := left.global_position
	var b := right.global_position
	var span := b-a
	if span.length_squared()<.001:return
	var x := span.normalized()
	var z := suit.global_basis.z.normalized()
	z=(z-x*x.dot(z)).normalized()
	var y := z.cross(x).normalized()
	var x_scale:=span.length()/(2.*MinerToolArt.DRILL_GRIP_HALF)
	tool.global_transform=Transform3D(Basis(x*x_scale,y,z),(a+b)*.5)
	if bit == null:return
	var toward := Vector3(worker.target.x-miner.position.x,0,worker.target.y-miner.position.z).normalized()
	var face := Vector3(worker.target.x,0.,worker.target.y)-toward*.515
	var free_tip := tool.to_global(MinerToolArt.DRILL_TIP)
	var gap := (face-free_tip).dot(toward)
	# Small physical slide towards the chosen face, with visible return
	# between blows; no geometric extension of the worker or navigation.
	var adjustment:=clampf(gap/maxf(.25,z.dot(toward)),-.098,.070)
	var stroke:=MinerDrillFX.strike_force(phase)
	bit.position.z=lerpf(0.,adjustment-.025*(1.-stroke),readiness)

func _prepare_shovel(suit: Node3D,progress: float,readiness: float) -> void:
	var left := suit.get_node_or_null("ArmLeft") as Node3D
	var right := suit.get_node_or_null("ArmRight") as Node3D
	if left==null or right==null:return
	var scoop := ShovelStroke.contact(progress)
	var lift := smoothstep(.30,.64,progress)*(1.-smoothstep(.74,.98,progress))
	var toss := smoothstep(.52,.75,progress)*(1.-smoothstep(.82,1.,progress))
	# One full purposeful scoop per simulated rubble grade, not thrashing
	# the tool up/down three times in a one-second legacy work tick.
	var active := maxf(.25,readiness)
	suit.rotation.x += (.24+.24*scoop-.19*lift)*active
	suit.rotation.z += .14*toss*active
	suit.position.z += (.10+.125*scoop)*active
	suit.position.y -= .042*scoop*active
	right.rotation.x=lerpf(-.58,-1.16,lift)*active
	left.rotation.x=lerpf(-.40,-.98,lift)*active
	right.rotation.z=-.29*active
	left.rotation.z=.25*active

func _anchor_shovel(sim,miner: Node3D,suit: Node3D,worker: Dictionary,active: bool) -> void:
	var left := suit.get_node_or_null("ArmLeft/GripLeft") as Node3D
	var right := suit.get_node_or_null("ArmRight/GripRight") as Node3D
	if left==null or right==null:return
	var tool := right.get_node_or_null("ShovelTool") as Node3D
	if not active:
		if miner.has_meta("shovel_work"):miner.remove_meta("shovel_work")
		if tool!=null and tool.visible:
			tool.scale=Vector3.ONE
			tool.rotation_degrees=Vector3(-26,-13,-13)
			tool.position=MinerToolArt.HOLD
		return
	if tool==null or not tool.visible:return
	var low := right.global_position
	var progress:=float(worker.progress)
	var scoop := ShovelStroke.contact(progress)
	var lift := smoothstep(.30,.64,progress)*(1.-smoothstep(.74,.98,progress))
	var toss := smoothstep(.52,.75,progress)*(1.-smoothstep(.82,1.,progress))
	var facing := Vector3(worker.target.x-miner.position.x,0,worker.target.y-miner.position.z).normalized()
	if facing.length_squared()<.001:facing=Vector3(suit.global_basis.z.x,0,suit.global_basis.z.z).normalized()
	var across := facing.cross(Vector3.UP)
	var wanted := Vector3(worker.target.x,.12,worker.target.y)-facing*(.43+.12*lift)+across*(.09+.26*toss)
	wanted.y+=.21*lift+.06*(1.-scoop)
	var shaft := low-wanted
	if shaft.length_squared()<.001:return
	var y := shaft.normalized()
	var z := (facing-y*y.dot(facing)).normalized()
	if z.length_squared()<.001:z=across.cross(y).normalized()
	var x := y.cross(z).normalized()
	# Keep the C-grip fixed at the actual right hand, aim the blade into
	# rubble and lift/tilt it; the other arm counterbalances the weight.
	tool.global_transform=Transform3D(Basis(x,y*1.33,z),low)
	var old: Dictionary=miner.get_meta("shovel_work",{})
	var cell: Vector2i=worker.target
	miner.set_meta("shovel_work",{"cell":cell,"progress":progress})
	if animation_paused or not old.has("cell") or old.get("cell")!=cell:return
	if float(old.get("progress",progress))>.53 or progress<.53:return
	# Only the actual lift/toss phase dislodges decorative rubble. No extra
	# ore nor a different terrain grade is generated by the presentation.
	var tip := tool.to_global(Vector3(0,-.229,.028))
	var direction := Vector3(cell.x-miner.position.x,0,cell.y-miner.position.z).normalized()
	var tang := direction.cross(Vector3.UP)
	var on_rubble := Vector3(cell.x,.15,cell.y)-direction*.37
	var origin := on_rubble.lerp(tip,.42)
	origin.y=maxf(.22,tip.y+.03)
	var end := on_rubble+tang*.23+direction*.10
	var geo := "ice" if _frozen_geology else ("lava" if _volcanic_geology else "wall")
	var burst := _collapse_art.burst(origin,end,absi(hash([cell,sim.elapsed_ticks,miner.get_instance_id()])),"shovel",geo)
	burst.name="ShovelStoneToss"
	add_child(burst)
	_collapse_bursts.append({"node":burst,"start":_collapse_clock(sim),"cell":cell})

func _hammer_hit(progress:float)->float:
	var phase:=fposmod(progress*3.,1.)
	return smoothstep(.20,.48,phase)*(1.-smoothstep(.55,.82,phase))

func _prepare_hammer(suit:Node3D,progress:float,ready:float)->void:
	var left:=suit.get_node_or_null("ArmLeft") as Node3D
	var right:=suit.get_node_or_null("ArmRight") as Node3D
	if left==null or right==null:return
	var hit:=_hammer_hit(progress)
	var use:=maxf(.22,ready)
	suit.rotation.x+=(.055+.11*hit)*use
	suit.rotation.z+=.085*(1.-hit)*use
	suit.position.z+=(.008+.035*hit)*use
	right.rotation.x=lerpf(-.48,-1.03,hit)*use
	right.rotation.z=-.39*use
	left.rotation.x=lerpf(-.55,-.76,hit)*use
	left.rotation.z=.24*use

func _anchor_hammer(sim,miner:Node3D,suit:Node3D,worker:Dictionary,active:bool)->void:
	var right:=suit.get_node_or_null("ArmRight/GripRight") as Node3D
	if right==null:return
	var tool:=right.get_node_or_null("HammerTool") as Node3D
	if not active:
		if miner.has_meta("hammer_work"):miner.remove_meta("hammer_work")
		if tool!=null and tool.visible:
			tool.scale=Vector3.ONE;tool.rotation_degrees=Vector3(27,-11,-19);tool.position=MinerToolArt.HOLD
		return
	if tool==null or not tool.visible:return
	var target:Vector2i=worker.target
	var toward:=Vector3(target.x-miner.position.x,0,target.y-miner.position.z).normalized()
	if toward.length_squared()<.001:return
	var across:=toward.cross(Vector3.UP)
	var hand:=right.global_position
	var progress:=float(worker.progress)
	var hit:=_hammer_hit(progress)
	var local_tip:=Vector3(.087,.139,.009)
	var size:=1.14
	var length:=local_tip.length()*size
	# The finish face of the steel brace projects out from the wall. Strike
	# toward it while keeping the existing C-grip centred on the hammer.
	var bound:=Vector3(target.x,hand.y,target.y)-toward*.708+across*.065
	var projected:=bound-hand
	projected.y=0.
	var rise:=sqrt(maxf(.003,length*length-projected.length_squared()))
	var contact:=bound+Vector3.UP*rise
	var desired:=contact-toward*.16*(1.-hit)+Vector3.UP*.12*(1.-hit)
	var base:=Basis(toward,Vector3.UP,toward.cross(Vector3.UP).normalized())
	var world_tip:=base*local_tip
	var aim:=desired-hand
	if aim.length_squared()<.0001:return
	var correction:=Basis(Quaternion(world_tip.normalized(),aim.normalized()))
	tool.global_transform=Transform3D((correction*base).scaled(Vector3.ONE*size),hand)
	var old:Dictionary=miner.get_meta("hammer_work",{})
	miner.set_meta("hammer_work",{"cell":target,"progress":progress})
	if animation_paused or not old.has("cell") or old.get("cell")!=target:return
	var current_strike:=floori(progress*3.+.51)
	var prior_strike:=floori(float(old.get("progress",progress))*3.+.51)
	if current_strike<=prior_strike:return
	var tip:=tool.to_global(local_tip)
	# A restrained contact scatter, never an explosion or a false structural
	# event. Stop/reinforce/save still obey the actual simulation state.
	if absf((bound-tip).dot(toward))>.12:return
	var landing:=tip-toward*.09+Vector3.DOWN*maxf(.03,tip.y-.12)
	var burst:=_collapse_art.burst(tip,landing,absi(hash([target,sim.elapsed_ticks])),"hammer","hard_rock")
	burst.name="BraceHammerImpact"
	add_child(burst)
	_collapse_bursts.append({"node":burst,"start":_collapse_clock(sim),"cell":target})

func _prepare_repair(suit:Node3D,worker:Dictionary)->void:
	var entry:Dictionary=_repair_jobs.get(worker.target,{})
	if entry.is_empty():return
	var right:=suit.get_node_or_null("ArmRight") as Node3D
	var left:=suit.get_node_or_null("ArmLeft") as Node3D
	if right==null or left==null:return
	var grip:=right.get_node_or_null("GripRight") as Node3D
	if grip==null:return
	var progress:=float(worker.progress)
	var engagement:=smoothstep(.0,.14,progress)
	var socket:Node3D=entry.node
	var bolt:Node3D=socket.get_node("ServiceBolt")
	var normal:=socket.global_basis.z.normalized()
	# Ratchet reversals rotate the handle about the actual local bolt axis.
	var angle:=_repair_angle(progress)
	var y:=Vector3.UP.rotated(normal,angle)
	var center:=bolt.global_position
	var desired_hand:=center-y*.115*1.18
	suit.rotation.x+=.16*engagement
	suit.position.z+=.205*engagement
	suit.position.y-=.024*engagement
	left.rotation.x=-.57*engagement
	left.rotation.z=.27*engagement
	var goal:=suit.to_local(desired_hand)-right.position
	if goal.length_squared()<.001:return
	var target_basis:=Basis(Quaternion(grip.position.normalized(),goal.normalized()))
	right.rotation=Vector3(lerp_angle(right.rotation.x,target_basis.get_euler().x,engagement),lerp_angle(right.rotation.y,target_basis.get_euler().y,engagement),lerp_angle(right.rotation.z,target_basis.get_euler().z,engagement))

func _anchor_repair(suit:Node3D,worker:Dictionary,active:bool)->void:
	var right:=suit.get_node_or_null("ArmRight/GripRight") as Node3D
	if right==null:return
	var tool:=right.get_node_or_null("RepairTool") as Node3D
	if tool==null or not tool.visible:return
	if not active:
		tool.scale=Vector3.ONE;tool.position=Vector3(0.,-.006,.038);tool.rotation_degrees=Vector3(77.,0.,-12.)
		return
	var entry:Dictionary=_repair_jobs.get(worker.target,{})
	if entry.is_empty():return
	var socket:Node3D=entry.node
	var bolt:Node3D=socket.get_node("ServiceBolt")
	var hand:=right.global_position
	var head:=bolt.global_position-hand
	if head.length_squared()<.001:return
	var y:=head.normalized()
	var z:=socket.global_basis.z.normalized()
	z=(z-y*y.dot(z)).normalized()
	if z.length_squared()<.001:return
	var x:=y.cross(z).normalized()
	# Wrench stays in the real C grip; its jaw points at the service bolt.
	tool.global_transform=Transform3D(Basis(x,y,z).scaled(Vector3.ONE*1.18),hand)

# Reservations belong to the display rig, not its inventory or pathfinder.
# Keep the landing through the empty-handed walk out. Do not shift existing
# miners when a nearer berth becomes free. A larger crew spills onto ground
# in front of the store rather than stacking a fourth miner on its cabinet.
# Compact authored generator deck: its edge is at 0.425 cells, 0.15576 high.
# Use the actual final approach side. Spare workers wait on the accessible
# approach, not atop the extractor or on the neighbouring Tool Store.
func _intake_landing_pose(w:Dictionary,anchor:Vector2i,side:Vector2i,lane:int,ground_y:float)->Vector3:
	var d:=Vector2(w.pos)-Vector2(anchor)
	var travel:=d.length()
	if travel>=1.:return Vector3.INF
	var normal:=Vector2(side)
	var across:=Vector2(-normal.y,normal.x)
	var stop:=normal*.425
	if lane>0:stop=normal*(.81+.38*floorf(float(lane-1)/3.))+across*(float((lane-1)%3-1)*.38)
	var k:=smoothstep(0.,.95,travel)
	var local:=d+stop*(1.-k)
	# Take a fixed-length path around the cabinet when leaving by another edge.
	# Interpolating angular speed around a square causes a visible corner jump.
	if travel>.0001 and d.normalized().dot(normal)<.99:
		var exit:=d.normalized()
		var lateral:=signf(exit.dot(across))
		if is_zero_approx(lateral):lateral=1. if lane%2==0 else -1.
		var first:=normal*.435+across*lateral*.435
		var second:=(-normal*.435+across*lateral*.435) if exit.dot(normal)<-.5 else first
		var step_down:=second.lerp(exit,.13)
		var walk:PackedVector3Array=[Vector3(stop.x,.15576 if lane==0 else 0.,stop.y),Vector3(first.x,.15576,first.y),Vector3(second.x,.15576,second.y),Vector3(step_down.x,.04,step_down.y),Vector3(exit.x,ground_y,exit.y)]
		var length:=0.
		for j in range(1,walk.size()):length+=walk[j-1].distance_to(walk[j])
		var left:=length*travel
		for j in range(1,walk.size()):
			var segment:=walk[j-1].distance_to(walk[j])
			if left<=segment and segment>.0001:return Vector3(anchor.x,0,anchor.y)+walk[j-1].lerp(walk[j],left/segment)
			left-=segment
		return Vector3(anchor.x,0,anchor.y)+walk[-1]
	var y:=.15576*(1.-smoothstep(.426,.49,maxf(absf(local.x),absf(local.y))))+ground_y*smoothstep(.48,.88,travel)
	return Vector3(anchor.x+local.x,y,anchor.y+local.y)

func _depot_berth(index:int)->int:
	if index<miners.size() and miners[index].has_meta(&"depot_berth"):
		return int(miners[index].get_meta(&"depot_berth"))
	var taken:Dictionary={}
	for miner in miners:
		if miner.has_meta(&"depot_berth"):taken[int(miner.get_meta(&"depot_berth"))]=true
	# First three worker IDs have stable preferred stations on reload.
	var preferred:=index%3
	if not taken.has(preferred):return preferred
	var slot:=0
	while taken.has(slot):slot+=1
	return slot

func _depot_berth_point(slot:int)->Vector3:
	# Measured on the transformed Tool Store GLB, not its AABB:
	# steel intake plate in the centre and the two side steps ahead of the racks.
	match slot:
		0:return Vector3(0,.368,.37)
		1:return Vector3(-.285,.265,.321)
		2:return Vector3(.285,.265,.321)
	return Vector3(float((slot-3)%3-1)*.35,0.,.70+float((slot-3)/3)*.37)

func _depot_pickup_active(sim,worker:Dictionary)->bool:
	var door:Vector2i=sim.base+Vector2i(sim.structures.get(sim.base,{}).get("field_store_front",Vector2i.ZERO))
	return (worker.state=="fetching_tool" and worker.cell==door and worker.target==sim.base
		and worker.path.is_empty() and float(worker.get("stun",0.0))<=0.0 and _revealed(sim,sim.base))

func _sync_miner_hand(suit: Node3D, worker: Dictionary, in_vehicle: bool, selected: bool, sim, drill_phase: float = 0.0, readiness: float = 1.0, resting_drill:=false) -> void:
	if in_vehicle:
		return
	var arm := suit.get_node_or_null("ArmRight") as Node3D
	if arm == null: return
	var grip := arm.get_node_or_null("GripRight") as Node3D
	if grip == null: return
	var current := ""
	var pickup := _depot_pickup_active(sim,worker)
	var pickup_progress := float(worker.progress) if pickup else 0.0
	var guard_ready:bool=sim._guard_on_duty(worker) and worker.state in ["idle","direct_move"] and worker.get("cargo","").is_empty() and worker.get("cargo_units",[]).is_empty() and float(worker.get("stun",0.))<=0.
	var job_active: bool = not resting_drill and worker.state in ["digging","reinforcing"] and worker.path.is_empty()
	if resting_drill:current="drill"
	elif worker.state=="patching_erosion" and worker.path.is_empty():current="shovel"
	elif job_active and worker.get("cargo","").is_empty():
		current = "hammer" if worker.state == "reinforcing" else ("shovel" if sim.cells.get(worker.target,"") == "rubble" else "drill")
	elif pickup and pickup_progress >= .42:
		current = str(worker.get("tool_pending",""))
	elif guard_ready:
		# The actual armed defender visibly carries the real tool even when
		# not selected. The local defense logic tries Freezer before Pusher.
		current="light_guard" if worker.get("tools",[]).has("light_guard") and not worker.get("light_guard_spent",false) else "freezer" if worker.get("tools",[]).has("freezer") else "pusher"
	elif selected and worker.state == "idle" and worker.get("cargo","").is_empty():
		var inventory: Array = worker.get("tools",[])
		if not inventory.is_empty(): current = str(inventory.back())
	var tool_name := {"drill":"DrillTool","shovel":"ShovelTool","hammer":"HammerTool","freezer":"FreezerTool","pusher":"PusherTool","light_guard":"LightGuardTool"}
	for tool in tool_name:
		var mesh := grip.get_node_or_null(tool_name[tool]) as Node3D
		if current == tool and mesh == null:
			mesh = _miner_tools.tool(tool)
			if mesh != null: grip.add_child(mesh)
		if mesh != null:
			mesh.visible = current == tool
	if pickup:
		var reach := smoothstep(0.0,.43,pickup_progress)
		var lift := smoothstep(.47,1.0,pickup_progress)
		arm.rotation.x = lerpf(lerpf(-.22,-.93,reach),-.43,lift)
		arm.rotation.z = -.16*reach*(1.0-lift)
		var second := suit.get_node_or_null("ArmLeft") as Node3D
		if second!=null:second.rotation.x = -.35*reach*(1.0-lift)
	elif guard_ready and not current.is_empty():
		# Ready carriage is not a shot. The separate physical contact signal
		# exclusively drives the firing pose/pulse; armor and cargo stay real.
		arm.rotation.x=-.64 if worker.state=="idle" else -.46
		arm.rotation.z=-.12
		var support:=suit.get_node_or_null("ArmLeft") as Node3D
		if support!=null:
			support.rotation.x=-.34 if worker.state=="idle" else -.25
			support.rotation.z=.14
	elif not current.is_empty():
		var stroke := -0.43
		if job_active:
			stroke = -0.85 - MinerDrillFX.strike_force(drill_phase)*.15 if current == "drill" \
				else -0.83 + sin(float(worker.progress)*TAU*3.0)*.29
		arm.rotation.x = stroke*readiness if job_active else stroke

func _round_truck_wheels(rig: Node3D) -> void:
	# The truck hull is stretched longitudinally for presentation. Cancel only
	# that anisotropy at each hub, before the authored wheel rotates.
	# Preserve lateral dimensions, axle location and ground-facing radius.
	var correction := rig.scale.y / maxf(rig.scale.z,0.001)
	for i in 4:
		var wheel := rig.find_child("Wheel%d" % i,true,false) as Node3D
		if wheel == null: continue
		var sleeve := Node3D.new()
		sleeve.name = "RoundTire%d" % i
		sleeve.position = wheel.position
		sleeve.scale.z = correction
		wheel.get_parent().add_child(sleeve)
		wheel.reparent(sleeve,false)
		wheel.position = Vector3.ZERO

func _animate_digger_cutters(rig: Node3D, worker: Dictionary, dt: float) -> void:
	if dt <= 0.0: return
	var cutting: bool = worker.state == "digging" and worker.path.is_empty()
	# A field upgrade adds carbide beyond the stock rotor's swept radius.
	var upgraded: bool = worker.get("vehicle_upgraded",false)
	var target := (-0.018 if cutting else -0.026) if upgraded else (0.010 if cutting else 0.0)
	for part in ["CutterSlideLeft","CutterSlideRight","CutterSlideCenter"]:
		var slide := rig.find_child(part,true,false) as Node3D
		if slide != null:
			slide.position.z = move_toward(slide.position.z,0.295 + target,dt * 0.32)

func _roll_road_wheels(rig: Node3D, travel: float, radius: float) -> void:
	var turn := travel/maxf(.001,radius*rig.scale.z)
	if turn <= 0.0001:
		return
	for idx in 6:
		var wheel := rig.find_child("Wheel%d" % idx,true,false) as Node3D
		if wheel != null and wheel.visible:
			wheel.rotate_x(turn)

func _animate_chrome_crusher(rig: Node3D, worker: Dictionary, travel: float, dt: float) -> void:
	var working: bool = worker.state == "digging" and worker.path.is_empty()
	if worker.vehicle == "chrome_crusher" and not animation_paused:
		var head := rig.find_child("DrillHead",true,false) as Node3D
		if head != null:
			var wall := terrain.get(worker.target) as MeshInstance3D if working else null
			_pose_crusher_auger(rig,head,wall,working,dt,1.0)
			var twin_mount := head.get_parent().get_parent().get_parent().get_node_or_null("DrillMountRight") as Node3D
			if twin_mount != null and twin_mount.visible:
				var twin := twin_mount.get_node("DrillCarriage/DrillHeadRight") as Node3D
				_pose_crusher_auger(rig,twin,wall,working,dt,-1.0)
	if travel > 0.0001:
		for side in ["Left", "Right"]:
			for axle in range(3):
				var wheel := rig.find_child("Wheel%s%d" % [side,axle],true,false) as Node3D
				if wheel != null:
					wheel.rotate_x(travel / (0.15 if worker.vehicle == "small_laser_cutter" else 0.21))

# Stop the visual nose at the actual near-side mesh, not at the middle of
# the tile. The logical actor, job duration and collision grid stay unchanged.
func _pose_rig_face(sim,index:int,rig:Node3D,w:Dictionary,dt:float)->bool:
	var parent:=rig.get_parent_node_3d()
	var target:Vector2i=w.target
	var axis:=parent.global_basis.z.normalized()
	var flat:=Vector2(axis.x,axis.z)
	var delta:=Vector2(target)-Vector2(w.pos)
	var cutting:bool=w.state=="digging" and w.path.is_empty() and not sim.finished
	var approach:bool=w.vehicle=="granite_grinder" and w.state=="moving"
	var valid:bool=(cutting or approach) and delta.length()<2.3 and flat.dot(delta.normalized())>.985 and _revealed(sim,target) and _revealed(sim,w.cell) and _high(kinds.get(target,"")) and terrain.has(target)
	var old_offset:Vector3=rig.get_meta("cut_backstep",Vector3.ZERO)
	var desired:=Vector3.ZERO
	var impact:=Vector3.ZERO
	if valid:
		var wall:MeshInstance3D=terrain[target]
		var bit:Node3D=rig.find_child("DrillHead" if w.vehicle=="chrome_crusher" else "Bit",true,false)
		if bit==null:return false
		# The axes of the two transverse Digger drums and both axial augers
		# differ. Ray through the actual working part, including its lateral offset.
		var approach_cell:=target-Vector2i(roundi(flat.x),roundi(flat.y))
		var key:Array=[approach_cell,wall.get_instance_id()]
		if rig.get_meta("cut_face_key",[])!=key:
			var start:=bit.global_position-axis*(bit.global_position-parent.global_position).dot(axis)
			start+=axis*(Vector2(approach_cell)-Vector2(start.x,start.z)).dot(flat)
			impact=start+axis*_chrome_visual_contact(wall,start,axis)
			rig.set_meta("cut_face_point",impact);rig.set_meta("cut_face_key",key)
		else:impact=rig.get_meta("cut_face_point")
		if w.vehicle=="granite_grinder":
			if not rig.has_meta("cut_nose"):
				var bounds:=_local_mesh_bounds(bit,rig.global_transform.affine_inverse()*bit.global_transform)
				rig.set_meta("cut_nose",bounds.end.z*rig.scale.z)
			var behind:=approach_cell-(target-approach_cell)
			# Don't move the body back into an unsurveyed wall or across liquid.
			var limit:=1.0 if _visible_kind(sim,behind) in ["floor","rubble"] else .36
			var overlap:float=rig.get_meta("cut_nose")-(impact-parent.global_position).dot(axis)-.024
			desired=-axis*clampf(overlap,0.,limit)
	if w.vehicle=="granite_grinder":
		# As the actor approaches the wall this increases by precisely its last
		# forward travel. On departure let the visual stance settle gently.
		var offset:=desired if valid else old_offset.move_toward(Vector3.ZERO,dt*2.7)
		rig.position=parent.global_basis.inverse()*offset;rig.set_meta("cut_backstep",offset)
	if not valid or not cutting:return false
	var kind:String=kinds[target]
	var frozen:=_frozen_geology and kind in ["dirt","wall","hard","hard_rock","solid","solid_rock"]
	_rig_cuttings.sync(self,index,target,kind,impact-axis*.042,-axis,float(w.progress),dt,cam.global_basis,frozen)
	return true

func _pose_crusher_auger(rig: Node3D, head: Node3D, wall: MeshInstance3D, working: bool, dt: float, spin: float) -> void:
	var carriage := head.get_parent() as Node3D
	var reach := .027
	if working:
		head.rotate_z(dt * 26.0 * spin)
	if wall != null:
		if wall.get_instance_id() != carriage.get_meta("contact_wall",0):
			var axis := rig.global_basis.z.normalized()
			var base := head.global_position-axis*(head.global_position-rig.global_position).dot(axis)
			var distance := _chrome_visual_contact(wall,base,axis)
			carriage.set_meta("contact_wall",wall.get_instance_id())
			carriage.set_meta("contact_extension",clampf(distance/rig.scale.z-.326,.027,.215))
		reach = carriage.get_meta("contact_extension",reach)
	elif carriage.has_meta("contact_wall"):
		carriage.remove_meta("contact_wall")
	carriage.position.z = move_toward(carriage.position.z,reach,dt*1.6)

func _chrome_visual_contact(wall: MeshInstance3D, start: Vector3, direction: Vector3) -> float:
	if wall.mesh == null: return .36
	var origin := wall.to_local(start)
	var dir := wall.to_local(start+direction)-origin
	var faces: PackedVector3Array = wall.mesh.get_faces()
	var distance := INF
	for i in range(0,faces.size(),3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin,dir,faces[i],faces[i+1],faces[i+2])
		if hit != null:
			var project: float = (wall.to_global(hit)-start).dot(direction)
			if project>.24: distance = minf(distance,project)
	return distance if distance != INF else .36

# Aim the emitter independently of the chassis. A stationary cutter must
# not rotate its entire vehicle (or seat and wheels) to aim at a wall.
var mobile_mining_index := -1
func _apply_large_cutter_dual(rig:Node3D,installed:bool)->void:
	var primary:=rig.find_child("BeamEmitter",true,false) as Node3D
	var secondary:=rig.find_child("BeamEmitterSecondary",true,false) as Node3D
	if primary==null or secondary==null:return
	primary.position.x=-.25 if installed else 0.0
	primary.scale=Vector3.ONE*.62 if installed else Vector3.ONE
	secondary.visible=installed

func aim_mobile_emitter(index:int,cell:Vector2i)->bool:
	if not fleets.has(index) or index < 0 or index >= miners.size():return false
	var rig:Node3D=fleets[index]
	var aimed:=false
	for name_ in ["BeamEmitter","BeamEmitterSecondary"]:
		var emitter:=rig.find_child(name_,true,false) as Node3D
		if emitter==null or not emitter.visible:continue
		var parent:=emitter.get_parent_node_3d()
		var aim:=parent.to_local(to_global(Vector3(cell.x,0.53,cell.y)))-emitter.position
		if Vector2(aim.x,aim.z).length_squared()<=.0001:continue
		emitter.rotation.y=atan2(aim.x,aim.z)
		aimed=true
	return aimed

func announce_crusher_excavation(index: int, cell: Vector2i) -> void:
	if not aim_mobile_emitter(index,cell):return
	# A fresh shot replaces only this vehicle's prior brief art. Other
	# vehicles' genuine shots and independent sonic effects may coexist.
	_clear_field_impulses(index)
	for marker in ["BeamOrigin","BeamOriginSecondary"]:
		var emitter:=fleets[index].find_child(marker,true,false) as Node3D
		if emitter==null or not emitter.is_visible_in_tree():continue
		var start := to_local(emitter.global_position)
		var end := Vector3(cell.x,0.53,cell.y)
		var length:=start.distance_to(end)
		if length<.001:continue
		var pulse := _piece(self,(start + end)*0.5,Vector3(0.048,0.048,length),"80ffe1","box",true)
		pulse.name = "CrusherMiningPulse" if marker=="BeamOrigin" else "CrusherMiningPulseTwin"
		pulse.look_at(to_global(end),Vector3.UP)
		_field_impulses.append({"kind":"beam","node":pulse,"start":_transient_clock(),"source":index,"length":length})

# Physical arrival is tied to a real paid vehicle commission, not to
# first rendering, parking, loading a completed save, or an arbitrary tile.
func announce_empty_vehicle_arrival(cell:Vector2i,clock:float)->void:
	_clear_empty_arrival(cell)
	_empty_vehicle_arrivals[cell]={"start":clock if clock>=0. else _idle_fallback_time,"node":null}

func _clear_empty_arrival(cell:Vector2i)->void:
	if not _empty_vehicle_arrivals.has(cell):return
	var fx:Node3D=_empty_vehicle_arrivals[cell].node
	if is_instance_valid(fx):fx.hide();fx.queue_free()
	_empty_vehicle_arrivals.erase(cell)

func _sync_empty_arrivals(sim,clock:float)->void:
	for c:Vector2i in _empty_vehicle_arrivals.keys():
		var entry:Dictionary=_empty_vehicle_arrivals[c]
		var age:=maxf(0.,clock-float(entry.start))
		if age>=VEHICLE_ARRIVAL.DURATION or sim.finished or sim.failed or not parked.has(c):
			_clear_empty_arrival(c);continue
		var rig:Node3D=parked[c]
		var fx:Node3D=entry.node
		if not is_instance_valid(fx):
			fx=VEHICLE_ARRIVAL.new()
			fx.setup(rig.get_meta("pick_bounds",AABB()),rig.scale)
			add_child(fx);entry.node=fx
		fx.position=Vector3(rig.position.x,.13 if sim.parked_vehicles[c].get("on_super_pad",false) else 0.,rig.position.z)
		fx.rotation.y=rig.rotation.y
		fx.pose(age/VEHICLE_ARRIVAL.DURATION)

func announce_land_vehicle_arrival(index:int,cell:Vector2i,kind:String,clock:float)->void:
	if kind not in ["small_digger","small_truck","granite_grinder","loader_dozer","chrome_crusher","small_laser_cutter","large_laser_cutter"]:return
	_clear_land_vehicle_arrival(index)
	_land_vehicle_arrivals[index]={"cell":cell,"kind":kind,"start":clock if clock>=0. else _idle_fallback_time,"node":null,"poses":[]}

func _restore_arrival_poses()->void:
	for entry in _land_vehicle_arrivals.values():
		for record in entry.poses:
			var node:Node3D=record[0]
			if is_instance_valid(node):node.position=record[1]
		entry.poses.clear()

func _clear_land_vehicle_arrival(index:int)->void:
	if not _land_vehicle_arrivals.has(index):return
	var entry:Dictionary=_land_vehicle_arrivals[index]
	for record in entry.poses:
		var n:Node3D=record[0]
		if is_instance_valid(n):n.position=record[1]
	var effect:Node3D=entry.node
	if is_instance_valid(effect):
		effect.hide();effect.queue_free()
	_land_vehicle_arrivals.erase(index)

func _arrival_lift(entry:Dictionary,node:Node3D,amount:float)->void:
	entry.poses.append([node,node.position])
	node.position.y+=amount

func _sync_land_vehicle_arrivals(sim,clock:float)->void:
	for index in _land_vehicle_arrivals.keys():
		var entry:Dictionary=_land_vehicle_arrivals[index]
		if index<0 or index>=sim.workers.size() or not fleets.has(index) or sim.finished or sim.failed:
			_clear_land_vehicle_arrival(index);continue
		var w:Dictionary=sim.workers[index]
		var rig:Node3D=fleets[index]
		var age:=maxf(0.,clock-float(entry.start))
		if age>=VEHICLE_ARRIVAL.DURATION or w.vehicle!=entry.kind or w.state!="idle" or not w.path.is_empty() or Vector2(w.pos).distance_to(Vector2(entry.cell))>.03 or not miners[index].visible:
			_clear_land_vehicle_arrival(index);continue
		var t:=age/VEHICLE_ARRIVAL.DURATION
		var fx:Node3D=entry.node
		if not is_instance_valid(fx):
			fx=VEHICLE_ARRIVAL.new()
			fx.setup(rig.get_meta("pick_bounds",AABB()),rig.scale)
			add_child(fx);entry.node=fx
		fx.position=miners[index].position
		fx.rotation.y=miners[index].rotation.y
		fx.pose(t)
		# The original Walker has separate body and leg teleport scenes;
		# settle its actual imported foot groups before seating the body.
		if w.vehicle=="granite_grinder":
			var left:=rig.find_child("FootLeft",true,false) as Node3D
			var right:=rig.find_child("FootRight",true,false) as Node3D
			if left!=null and right!=null and left.get_parent()==right.get_parent():
				var scale_y:=maxf(.001,rig.scale.y)
				var lift_body:=.34*(1.-smoothstep(.10,.82,t))/scale_y
				var body_root:=left.get_parent()
				for child in body_root.get_children():
					if child is Node3D and child not in [left,right]:
						_arrival_lift(entry,child,lift_body)
				var driver:=rig.find_child("Driver",true,false) as Node3D
				if driver!=null and driver.get_parent()!=body_root and not body_root.is_ancestor_of(driver):
					_arrival_lift(entry,driver,lift_body)
				_arrival_lift(entry,left,.17*(1.-smoothstep(0.,.38,t))/scale_y)
				_arrival_lift(entry,right,.17*(1.-smoothstep(.05,.46,t))/scale_y)
				continue
		_arrival_lift(entry,rig,.19*(1.-smoothstep(.06,.77,t)))

# Visual-only departure of a genuinely removed, formerly rendered building.
# The receipt already exists on the ground and the network was recalculated.
# Keep the visual on the same simulation clock as the mine, not wall time.
func announce_building_departure(cell:Vector2i,clock:float)->void:
	var record:Dictionary=buildings.get(cell,{})
	if record.is_empty():return
	_clear_building_departure(cell)
	var source:Node3D=record.node
	var ghost:=source.duplicate(0) as Node3D
	ghost.name="BuildingDepartureGhost"
	ghost.process_mode=Node.PROCESS_MODE_DISABLED
	add_child(ghost)
	ghost.global_transform=source.global_transform
	source.hide()
	var light:=_frame("9de8ff")
	light.name="BuildingDepartureRing"
	light.position=Vector3(cell.x,.16,cell.y)
	_building_departures[cell]={"ghost":ghost,"ring":light,"start":clock,"origin":ghost.position,"scale":ghost.scale}
	_sync_building_departures(clock)

func _clear_building_departure(cell:Vector2i)->void:
	if not _building_departures.has(cell):return
	var entry:Dictionary=_building_departures[cell]
	for part in [entry.ghost,entry.ring]:
		if is_instance_valid(part):part.hide();part.queue_free()
	_building_departures.erase(cell)

func _sync_building_departures(clock:float)->void:
	for cell in _building_departures.keys():
		var entry:Dictionary=_building_departures[cell]
		var phase:=clampf((clock-float(entry.start))/.72,0.,1.)
		if phase>=1.0:
			_clear_building_departure(cell);continue
		var rise:=smoothstep(.0,.83,phase)
		entry.ghost.position=Vector3(entry.origin)+Vector3.UP*(.20+1.25*rise)
		entry.ghost.scale=Vector3(entry.scale)*maxf(.03,1.-smoothstep(.14,.92,phase))
		entry.ring.position=Vector3(cell.x,.16+1.1*rise,cell.y)
		entry.ring.scale=Vector3.ONE*(1.15-.75*rise)

func announce_vehicle_departure(cell: Vector2i) -> void:
	_departure_shimmer(cell,"VehicleDeparture",1.0)

func announce_miner_arrival(bay: Vector2i) -> void:
	_arrival_effects = _arrival_effects.filter(func(fx): return is_instance_valid(fx))
	if _arrival_effects.size() >= 4:
		var old: Node3D = _arrival_effects.pop_front()
		old.hide()
		old.queue_free()
	var effect: Node3D = REINFORCEMENT_LIGHT.burst()
	effect.position = Vector3(bay.x,0.07,bay.y)
	add_child(effect)
	_arrival_effects.append(effect)

func announce_miner_evacuation(cell: Vector2i) -> void:
	_departure_shimmer(cell,"MinerEvacuation",0.76)

func _departure_shimmer(cell: Vector2i, label: String, diameter: float) -> void:
	var lift := _frame("76e9ef")
	lift.name = label
	lift.position = Vector3(cell.x,0.12,cell.y)
	lift.scale = Vector3(1.05*diameter,1.0,1.05*diameter)
	var shimmer := _frame("b8f4ff")
	shimmer.name = label + "Echo"
	shimmer.position = lift.position + Vector3(0,0.28,0)
	shimmer.scale = Vector3(0.82*diameter,1.0,0.82*diameter)
	for ring in [lift,shimmer]:
		_departure_shimmers.append({"node":ring,"position":ring.position,"scale":ring.scale,"start":_transient_clock()})

func _transient_clock()->float:
	var clock:float=last_sim.elapsed_active_seconds() if last_sim!=null and "elapsed_ticks" in last_sim else -1.
	return clock if clock>=0. else _idle_fallback_time

func _remove_transient(node:Node3D)->void:
	if not is_instance_valid(node):return
	node.hide()
	if node.get_parent()!=null:node.get_parent().remove_child(node)
	node.queue_free()

func _clear_field_impulses(vehicle:int=-1)->void:
	var kept:Array[Dictionary]=[]
	for entry in _field_impulses:
		if vehicle>=0 and (entry.kind!="beam" or entry.source!=vehicle):
			kept.append(entry);continue
		_remove_transient(entry.node)
	_field_impulses=kept

func _sync_field_impulses(clock:float)->void:
	var kept:Array[Dictionary]=[]
	for entry in _field_impulses:
		var effect:MeshInstance3D=entry.node
		if not is_instance_valid(effect):continue
		var duration:=MOBILE_PULSE_SECONDS if entry.kind=="beam" else SONIC_WAVE_SECONDS
		var phase:=clampf((clock-float(entry.start))/duration,0.,1.)
		if phase>=1.-.000001:
			_remove_transient(effect);continue
		if entry.kind=="beam":
			# Narrow around the actual accepted emitter-to-target segment.
			# Never stretch a short beam to a unit tile or shrink a long one.
			var width:=lerpf(.048,.002,phase)
			effect.scale=Vector3(width,width,float(entry.length))
		else:
			var size:=lerpf(1.,5.5,phase)
			effect.scale=Vector3(size,1.,size)
			var material:StandardMaterial3D=effect.material_override
			var color:=material.albedo_color
			color.a=float(entry.alpha)*(1.-phase)
			material.albedo_color=color
		kept.append(entry)
	_field_impulses=kept

func _clear_departure_shimmers()->void:
	for entry in _departure_shimmers:_remove_transient(entry.node)
	_departure_shimmers.clear()

func _sync_departure_shimmers(clock:float)->void:
	var kept:Array[Dictionary]=[]
	for entry in _departure_shimmers:
		var ring:Node3D=entry.node
		if not is_instance_valid(ring):continue
		var phase:=clampf((clock-float(entry.start))/DEPARTURE_FX_SECONDS,0.,1.)
		if phase>=1.:
			_remove_transient(ring);continue
		var rise:=.5-.5*cos(PI*phase)
		ring.position=Vector3(entry.position)+Vector3.UP*.74*rise
		ring.scale=Vector3(entry.scale).lerp(Vector3(.24,1.,.24),phase)
		kept.append(entry)
	_departure_shimmers=kept

func _clear_mining_visuals(site:Vector2i=Vector2i(-1,-1))->void:
	var kept:Array[Node3D]=[]
	for effect in _mining_visuals:
		if not is_instance_valid(effect):continue
		if site!=Vector2i(-1,-1) and effect.get_meta("visual_site")!=site:
			kept.append(effect)
			continue
		_remove_transient(effect)
	_mining_visuals=kept

# Accepted mining shots are immediate simulation actions. Their existing
# visual streaks decay on the same clock, without re-firing from a save.
func _sync_mining_visuals(clock:float)->void:
	var kept:Array[Node3D]=[]
	for pulse in _mining_visuals:
		if not is_instance_valid(pulse):continue
		var phase:=clampf((clock-float(pulse.get_meta("visual_start",clock)))/STATIONARY_PULSE_SECONDS,0.,1.)
		if phase>=1.-.000001:
			_remove_transient(pulse);continue
		var thickness:=lerpf(.024,.002,phase)
		pulse.scale=Vector3(thickness,thickness,float(pulse.get_meta("visual_length")))
		kept.append(pulse)
	_mining_visuals=kept

func announce_stationary_mining(station: Vector2i, target: Vector2i) -> void:
	var record: Dictionary = buildings.get(station,{})
	if record.get("kind","") != "mining_laser": return
	var head := (record.node as Node3D).find_child("Head",true,false) as Node3D
	if head == null: return
	_clear_mining_visuals(station)
	var delta := Vector2(target-station)
	head.rotation.y = atan2(delta.x,delta.y)
	# The existing accepted mining action remains one simulation transaction.
	# A second visual streak is only decoration for the upgraded toy model.
	var end := Vector3(target.x,0.64,target.y)
	for name_ in ["BeamOrigin","BeamOriginSecond"]:
		var origin := head.get_node_or_null(name_) as Node3D
		if origin == null: continue
		var start := to_local(origin.global_position)
		var visual_length:=start.distance_to(end)
		var pulse := _piece(self,(start + end)*0.5,Vector3(0.024,0.024,visual_length),"c9ff36","box",true)
		pulse.name = "StationaryMiningPulse" if name_=="BeamOrigin" else "StationaryMiningPulseTwin"
		pulse.look_at(to_global(end),Vector3.UP)
		pulse.set_meta("visual_site",station)
		pulse.set_meta("visual_start",_transient_clock())
		pulse.set_meta("visual_length",visual_length)
		_mining_visuals.append(pulse)

func announce_truck_dump(index: int, units: Array, at: float) -> void:
	var rig:=fleets.get(index) as Node3D
	if not is_instance_valid(rig) or rig.get_meta("vehicle","") != "small_truck": return
	# Snapshot the contents actually released at the depot or on the ground. This is not a second inventory.
	rig.set_meta("dump_start",at if at>=0.0 else _idle_fallback_time)
	rig.set_meta("dump_units",units.duplicate())

func _animate_truck(rig: Node3D, worker: Dictionary, travel: float, sim_time: float, dt: float) -> void:
	if animation_paused: return
	_roll_road_wheels(rig,travel,.1650*rig.scale.y/maxf(rig.scale.z,0.001))
	var loaded: bool = worker.cargo != "" or not worker.cargo_units.is_empty()
	var bed := rig.find_child("TipBed",true,false) as Node3D
	if bed == null: return
	# The last step into the depot may still be visible on the event frame.
	# Interrupt only for a new departure, or if new cargo has been accepted.
	var interrupted:bool=loaded or (worker.state!="idle" and travel>.002)
	for name_ in ["OreLoad","CrystalLoad","Cargo"]:
		var load_:=rig.find_child(name_,true,false) as Node3D
		if load_!=null and load_.get_parent()!=bed:
			load_.reparent(bed,true)
			load_.set_meta("dump_rest",load_.position)
	var slide:=0.0
	if worker.state=="truck_field_tipping":
		# Physical field unloading saves its stopped phase, including a cold start.
		rig.set_meta("dump_start",sim_time-worker.progress*EarthmoverMotion.DUMP_SECONDS)
		if worker.progress<.42:rig.set_meta("dump_units",worker.field_dump_contents)
	if rig.has_meta("dump_start") and not interrupted:
		var phase:=clampf((sim_time-float(rig.get_meta("dump_start")))/EarthmoverMotion.DUMP_SECONDS,0.0,1.0)
		bed.rotation.x=EarthmoverMotion.dump_angle(phase)
		slide=-.11*smoothstep(.22,.42,phase) if phase<.42 else 0.0
		# Retain a visual copy on the bed until it reaches its discharge angle.
		if phase>=.42 and rig.has_meta("dump_units"): rig.remove_meta("dump_units")
		if phase>=1.0: rig.remove_meta("dump_start")
	else:
		if rig.has_meta("dump_start"): rig.remove_meta("dump_start")
		if rig.has_meta("dump_units"): rig.remove_meta("dump_units")
		bed.rotation.x=move_toward(bed.rotation.x,0.0,dt*4.4)
	for name_ in ["OreLoad","CrystalLoad","Cargo"]:
		var load_:=bed.get_node_or_null(name_) as Node3D
		if load_!=null and load_.has_meta("dump_rest"):
			load_.position=load_.get_meta("dump_rest")+Vector3(0,0,slide)
	var group:=bed.get_node_or_null("ExtendedLoad") as Node3D
	if group!=null: group.position.z=slide

# The existing meal mesh is handed across the powered tray, rather than
# spawning an additional serving. Saved feeding progress drives all motion.
func _support_tray_open(phase:float)->float:
	return smoothstep(0.,.10,phase)*(1.-smoothstep(.38,.60,phase))

func _sync_support_service(sim)->void:
	var used:Dictionary={}
	for i in sim.workers.size():
		var w:Dictionary=sim.workers[i]
		var station:Vector2i=w.target
		if w.state!="feeding" or not w.path.is_empty() or w.progress<=0. or not buildings.has(station) or _assembly_jobs.has(station) or not sim.structures.get(station,{}).get("powered",false) or i>=miners.size():continue
		var face:Vector2i=w.cell-station
		if face.length_squared()!=1 or not miners[i].visible:continue
		var miner:Node3D=miners[i]
		var meal:=miner.get_node_or_null("Meal") as Node3D
		if meal==null:continue
		var mount:Node3D=buildings[station].node
		var key:="MealHatch_%d_%d"%[face.x,face.y]
		var hatch:=mount.get_node_or_null(key) as Node3D
		if hatch==null:
			hatch=Node3D.new()
			hatch.name=key
			mount.add_child(hatch)
			hatch.rotation.y=atan2(float(face.x),float(face.y))-mount.rotation.y
			var tray:=_piece(hatch,Vector3(0,.47,.44),Vector3(.34,.042,.28),"416976")
			tray.name="PickupTray"
			var plate:=_piece(tray,Vector3(0,0,0),Vector3(.77,.03,.79),"80a0a4")
			plate.position=Vector3(0,.52,0)
			_piece(hatch,Vector3(0,.48,.385),Vector3(.35,.15,.035),"183237")
			_piece(hatch,Vector3(.139,.531,.406),Vector3(.031,.024,.016),"9fe268","box",true)
		used[hatch]=true
		hatch.show()
		var p:float=w.progress
		var open:=_support_tray_open(p)
		for other in sim.workers:
			if not is_same(other,w) and other.state=="feeding" and other.path.is_empty() and other.target==station and other.cell==w.cell:
				open=maxf(open,_support_tray_open(float(other.progress)))
		var tray:=hatch.get_node("PickupTray") as Node3D
		tray.position.z=.42+.195*open
		miner.rotation.y=atan2(float(-face.x),float(-face.y))
		var grab:=smoothstep(.16,.36,p)
		var held:=_held_item_center(miner)
		var from:=miner.to_local(tray.to_global(Vector3(0,1.08,0)))
		meal.position=from.lerp(held,grab)+Vector3.UP*.075*sin(PI*grab)
		meal.rotation=Vector3(.15*grab,.12*grab,-.05*grab)
	for entry in buildings.values():
		if entry.kind!="support_station":continue
		var station_node:Node3D=entry.node
		for child in station_node.get_children():
			if child.name.begins_with("MealHatch_") and not used.has(child):child.hide()

# Driller Night (Windows 1999), 1:27–1:32: green reads on the hands
# carrying the crystal. Tint existing grip surfaces, not the environment.
var _crystal_grip_materials: Dictionary = {}

func _sync_crystal_grips(miner: Node3D, carrying: bool) -> void:
	if bool(miner.get_meta("crystal_grips",false)) == carrying: return
	miner.set_meta("crystal_grips",carrying)
	for side in ["Left","Right"]:
		var grip := miner.get_node("Suit/Arm%s/Grip%s/Grip%sGeometry"%[side,side,side]) as MeshInstance3D
		for surface in grip.mesh.get_surface_count():
			if not carrying:
				grip.set_surface_override_material(surface,null)
				continue
			var base := grip.mesh.surface_get_material(surface) as StandardMaterial3D
			if base == null: continue
			if not _crystal_grip_materials.has(base):
				var tint := base.duplicate() as StandardMaterial3D
				tint.albedo_color = base.albedo_color.lerp(Color("#66bd3b"),.34)
				tint.emission_enabled = true
				tint.emission = Color("#58d92e")
				tint.emission_energy_multiplier = .52
				_crystal_grip_materials[base] = tint
			grip.set_surface_override_material(surface,_crystal_grip_materials[base])

func _sync_worker_cargo(i: int, worker: Dictionary, truck_contact := 0.0) -> void:
	var miner := miners[i]
	var vehicle: String = worker.get("vehicle","")
	var kind: String = worker.get("cargo","")
	var mounted := vehicle in DRIVEABLE
	var electrical: bool = kind == "discharged" or (kind == "crystal" and worker.state in ["fuel_deliver","recharge_return"])
	var at_cradle: bool = worker.state == "recharging" and worker.path.is_empty()
	var held := not mounted and not at_cradle and kind in ["ore","crystal","stud","discharged","barrier","fence_kit","quarry_kit"]
	var eating: bool = not mounted and worker.state == "feeding" and worker.path.is_empty() and worker.progress > 0.0
	var center := _carry_pose(miner,held or eating,worker)
	var meal := miner.get_node_or_null("Meal") as Node3D
	if eating:
		if meal == null:
			meal = _cargo_model("meal")
			meal.name = "Meal"
			miner.add_child(meal)
		meal.position = center
		meal.rotation = Vector3(0.13,0.12,-0.05)
	if meal != null:
		meal.visible = eating
	var name_ := "QuarryKitParcel" if kind=="quarry_kit" else "FenceKitCargo" if kind=="fence_kit" else "BarrierCargo" if kind=="barrier" else ("BatteryCargo" if electrical else "StudCargo" if kind == "stud" else "HandCargo")
	for node_name in ["BatteryCargo","StudCargo","HandCargo","BarrierCargo","FenceKitCargo","QuarryKitParcel"]:
		var load := miner.get_node_or_null(node_name) as Node3D
		if held and node_name == name_:
			if load == null or load.get_meta("resource_kind","") != kind:
				if load != null:
					miner.remove_child(load)
					load.queue_free()
				load = _fence_art.carried_section() if kind=="fence_kit" else _barrier_cargo_art.carried_barrier() if kind=="barrier" else _cargo_model(kind,electrical)
				load.name = name_
				load.set_meta("resource_kind",kind)
				miner.add_child(load)
			load.position = center
			load.rotation = Vector3(.12,PI*.5,0) if kind=="barrier" else Vector3(-0.15 if kind in ["crystal","discharged"] else 0.02,0.08,-0.09)
		if load != null:
			load.visible = held and node_name == name_
	_sync_crystal_grips(miner,held and name_ == "HandCargo" and kind == "crystal")
	if not fleets.has(i):
		return
	var rig: Node3D = fleets[i]
	if vehicle == "rapid_rider":
		# This boat carries one actual resource, not a generic heap of cargo.
		for legacy_name in ["OreLoad","CrystalLoad","Cargo"]:
			var shelf := rig.find_child(legacy_name,true,false) as Node3D
			if shelf != null: shelf.hide()
		var freight := rig.get_node_or_null("RapidFreight") as Node3D
		var carried_kind := str(worker.get("rapid_cargo",""))
		if carried_kind in ["ore","crystal"] and (freight == null or freight.get_meta("resource_kind","") != carried_kind):
			if freight != null:
				rig.remove_child(freight)
				freight.queue_free()
			freight = _cargo_model(carried_kind)
			freight.name = "RapidFreight"
			freight.set_meta("resource_kind",carried_kind)
			freight.position = Vector3(.015,.285,-.289)
			freight.rotation.y = -0.22
			rig.add_child(freight)
		if freight != null: freight.visible = carried_kind in ["ore","crystal"]
	elif vehicle=="loader_dozer":
		var units:Array=worker.get("cargo_units",[])
		var kit:=rig.get_node_or_null("DozerCargoKit") as Node3D
		if kit!=null:
			for j in 2:
				var resource_kind:String=units[j] if j<units.size() else ""
				var slot_name:="DozerFreight%d"%j
				var item:=kit.get_node_or_null(slot_name) as Node3D
				if item!=null and item.get_meta("resource_kind","")!=resource_kind:
					kit.remove_child(item);item.queue_free();item=null
				if item==null and resource_kind in ["ore","crystal"]:
					item=_cargo_model(resource_kind)
					item.name=slot_name
					item.set_meta("resource_kind",resource_kind)
					item.position=Vector3(-.237 if j==0 else .237,1.012,-.62)
					item.scale*=.64
					kit.add_child(item)
				if item!=null:item.visible=resource_kind!=""
	elif vehicle in CARGO_BED:
		var units: Array = worker.get("cargo_units",[])
		if vehicle == "small_truck" and units.is_empty() and kind.is_empty() and rig.has_meta("dump_units"):
			units=rig.get_meta("dump_units")
		var ore := units.has("ore") or kind == "ore"
		var crystal := units.has("crystal") or kind == "crystal"
		var ore_load := rig.find_child("OreLoad",true,false) as Node3D
		var crystal_load := rig.find_child("CrystalLoad",true,false) as Node3D
		var use_unit_load := vehicle == "small_truck"
		if ore_load != null: ore_load.visible = ore and not use_unit_load
		if crystal_load != null: crystal_load.visible = crystal and not use_unit_load
		if use_unit_load:
			_sync_truck_unit_load(rig,units if not units.is_empty() else [kind] if kind in ["ore","crystal"] else [],bool(worker.get("vehicle_upgraded",false)),truck_contact)
	# The walker's rear deck is not a full bed, but a carried resource still
	# rides on the model, not in an icon above the operator.
	if vehicle == "granite_grinder":
		var load := rig.get_node_or_null("DeckCargo") as Node3D
		if kind in ["ore","crystal"] and (load == null or load.get_meta("resource_kind","") != kind):
			if load != null:
				rig.remove_child(load)
				load.queue_free()
			load = _cargo_model(kind)
			load.name = "DeckCargo"
			load.set_meta("resource_kind",kind)
			load.position = Vector3(0,.68,-.40)
			rig.add_child(load)
		if load != null:
			load.visible = kind in ["ore","crystal"]

# The original PC asset tree contains a distinct minifigure place-down
# scene. Use our existing hand/body pose on the real successful drop, on
# simulation time. Never manufacture a carried copy or delay inventory.
func announce_manual_drop(index:int,cell:Vector2i,clock:float)->void:
	_manual_drop_poses[index]={"cell":cell,"start":clock}

func announce_spider_slip(index:int,cell:Vector2i,clock:float)->void:
	_spider_slip_poses[index]={"cell":cell,"start":clock}

func _spider_slip_amount(index:int,w:Dictionary,clock:float)->float:
	if not _spider_slip_poses.has(index):return 0.
	var entry:Dictionary=_spider_slip_poses[index]
	var age:=maxf(0.,clock-float(entry.start))
	if age>=.45 or w.vehicle!="" or w.cell!=entry.cell:
		_spider_slip_poses.erase(index);return 0.
	return smoothstep(-.02,.105,age)*(1.-smoothstep(.20,.45,age))

func _pose_exhaustion_breather(suit:Node3D,phase:float)->void:
	suit.set_meta("exhaustion_breather",phase)
	if phase<0.:return
	# Lower the tool, bend a little and recover. Feet stay on exactly the
	# simulated work face and the visible phase is reconstructed on Continue.
	var amount:=smoothstep(0.,.20,phase)*(1.-smoothstep(.72,1.,phase))
	suit.rotation.x+=.23*amount
	suit.position.y-=.025*amount
	var left:=suit.get_node_or_null("ArmLeft") as Node3D
	var right:=suit.get_node_or_null("ArmRight") as Node3D
	if left!=null:
		left.rotation.x=lerpf(left.rotation.x,-1.05+.12*sin(TAU*phase),amount)
		left.rotation.z=lerpf(left.rotation.z,.15,amount)
	if right!=null:
		right.rotation.x=lerpf(right.rotation.x,-.20,amount)
		right.rotation.z=lerpf(right.rotation.z,-.12,amount)

func _pose_spider_slip(suit:Node3D,amount:float)->void:
	# Short backward slip and recovery. No additional damage or motion.
	suit.rotation.x-=.93*amount
	suit.rotation.z+=.14*amount
	suit.position.y-=.14*amount
	var left:=suit.get_node_or_null("ArmLeft") as Node3D
	var right:=suit.get_node_or_null("ArmRight") as Node3D
	if left!=null and right!=null:
		left.rotation.x=lerpf(left.rotation.x,-1.30,amount)
		right.rotation.x=lerpf(right.rotation.x,-1.12,amount)
		left.rotation.z=lerpf(left.rotation.z,-.55,amount)
		right.rotation.z=lerpf(right.rotation.z,.55,amount)

func announce_bat_contact(flock_index:int,miner_index:int,target:Vector2i,panicked:bool,clock:float)->void:
	_bat_flock_contacts[flock_index]=clock
	if panicked:announce_miner_fright(miner_index,target,clock)

func announce_miner_fright(miner_index:int,target:Vector2i,clock:float)->void:
	_bat_panic_poses[miner_index]={"start":clock,"target":target}

func _bat_panic_amount(index:int,w:Dictionary,clock:float)->float:
	if not _bat_panic_poses.has(index):return 0.
	var entry:Dictionary=_bat_panic_poses[index]
	var age:=maxf(0.,clock-float(entry.start))
	# The real command owns the route. Stop the visual when gameplay
	# moves to another job or when the short frightened step ends.
	if age>=1.45 or w.vehicle!="" or not w.cargo.is_empty() or w.target!=entry.target or w.state not in ["direct_move","idle"] or (w.state=="idle" and w.stun<=0.):
		_bat_panic_poses.erase(index)
		return 0.
	return smoothstep(-.02,.11,age)*(1.-smoothstep(.95,1.45,age))

func _pose_bat_panic(suit:Node3D,w:Dictionary,amount:float,clock:float)->void:
	var flinch:=float(w.stun)>0.
	var swing:=sin(clock*18.)*(0.15 if flinch else .30)
	suit.rotation.x+=(-.22 if flinch else .20)*amount
	suit.rotation.z+=.13*amount*sin(clock*9.)
	var left:=suit.get_node_or_null("ArmLeft") as Node3D
	var right:=suit.get_node_or_null("ArmRight") as Node3D
	if left==null or right==null:return
	left.rotation.x=lerpf(left.rotation.x,-2.05+swing,amount)
	right.rotation.x=lerpf(right.rotation.x,-1.85-swing,amount)
	left.rotation.z=lerpf(left.rotation.z,-.47,amount)
	right.rotation.z=lerpf(right.rotation.z,.47,amount)

func _manual_drop_reach(index:int,worker:Dictionary,clock:float)->float:
	if not _manual_drop_poses.has(index):return 0.0
	var entry:Dictionary=_manual_drop_poses[index]
	var elapsed:=maxf(0.0,clock-float(entry.start))
	if elapsed>=.52 or worker.state!="idle" or worker.vehicle!="" or worker.cell!=entry.cell or not worker.cargo.is_empty() or not worker.path.is_empty():
		_manual_drop_poses.erase(index)
		return 0.0
	return .94*smoothstep(0.0,.13,elapsed)*(1.0-smoothstep(.22,.52,elapsed))

# Capture the actual rendered cargo immediately before a ground delivery.
func visible_construction_setdowns(sim) -> Dictionary:
	var hands := {}
	for i in mini(miners.size(), sim.workers.size()):
		var worker: Dictionary = sim.workers[i]
		if worker.get("cargo","") not in ["ore","stud","crystal","barrier"] or float(worker.get("progress",0.0)) < .65 or _construction_setdown_amount(worker) <= 0.0:
			continue
		var miner := miners[i]
		var hand := miner.get_node_or_null("BarrierCargo" if worker.cargo=="barrier" else ("StudCargo" if worker.cargo=="stud" else "HandCargo")) as Node3D
		if hand != null and hand.is_visible_in_tree():
			hands[i] = [worker.supply_site,worker.cargo,hand.global_transform]
	return hands

func _construction_setdown_amount(worker: Dictionary) -> float:
	if worker.state != "supply_deliver" or not worker.vehicle.is_empty() or not worker.path.is_empty() or worker.cell != worker.supply_site:
		return 0.0
	return smoothstep(0.0,0.82,float(worker.progress))

func _carry_pose(miner: Node3D, holding: bool, worker: Dictionary) -> Vector3:
	var center := Vector3(0,.50,.23)
	if worker.get("vehicle","") in DRIVEABLE:
		return center
	var left := miner.get_node_or_null("Suit/ArmLeft") as Node3D
	var right := miner.get_node_or_null("Suit/ArmRight") as Node3D
	if left == null or right == null:
		return center
	var reach := float(miner.get_meta("handle_reach",0.0))
	if not holding and reach >= .015:
		for arm in [left,right]:
			arm.rotation.x = lerpf(0.0,-.27,reach)
			arm.rotation.z = -signf(arm.position.x)*.50*reach
		return center
	if not holding:
		left.rotation.x = 0.0
		left.rotation.z = 0.0
		right.rotation.z = 0.0
		return center
	var gait: float = miner.get_meta("gait",0.0)
	var suit := miner.get_node("Suit") as Node3D
	var bounce := 0.058*sin(gait*0.52)*float(suit.get_meta("walk_weight",0.0))
	for arm in [left,right]:
		arm.rotation.x = lerpf(-1.11 + bounce,-0.23,reach)
		arm.rotation.z = -signf(arm.position.x)*lerpf(.43,.54,reach)
	return _held_item_center(miner)

func _held_item_center(miner: Node3D) -> Vector3:
	var center := Vector3(0,.50,.23)
	var grip_l := miner.get_node_or_null("Suit/ArmLeft/GripLeft") as Node3D
	var grip_r := miner.get_node_or_null("Suit/ArmRight/GripRight") as Node3D
	if grip_l != null and grip_r != null:
		center = miner.to_local((grip_l.global_position+grip_r.global_position)*0.5)
	return center+Vector3(0,-.016,.031)

func _reanchor_held_items(miner: Node3D) -> void:
	for name_ in ["HandCargo","BatteryCargo","StudCargo","BarrierCargo","Meal"]:
		var item := miner.get_node_or_null(name_) as Node3D
		if item != null and item.visible:
			item.position = _held_item_center(miner)

func _cargo_model(kind: String, electrical := false) -> Node3D:
	var model := Node3D.new()
	match kind:
		"quarry_kit":
			# An abstract sealed delivery case, not a reconstruction of retail art.
			_piece(model,Vector3.ZERO,Vector3(.23,.135,.17),"b46137")
			_piece(model,Vector3(0,.068,0),Vector3(.24,.018,.18),"eac47f")
		"ore","crystal","discharged":
			if electrical or kind == "discharged":
				var battery := _recharge_art.create_crystal(kind == "discharged")
				battery.position.y = -.108*ClassicCrystal.SIZE_FACTOR
				model.add_child(battery)
			else:
				model.add_child(_carry_art.carried(kind))
		"meal":
			# Thin laminated sandwich; it is in the hands only during the meal.
			_piece(model,Vector3(0,-.024,0),Vector3(.191,.024,.126),"ab6c39","hex")
			_piece(model,Vector3(0,-.007,0),Vector3(.178,.019,.119),"eece8f","hex")
			_piece(model,Vector3(0,.006,0),Vector3(.200,.009,.138),"6b9a44","hex")
			_piece(model,Vector3(.006,.013,.004),Vector3(.167,.007,.123),"bb6547","hex")
			_piece(model,Vector3(0,.029,0),Vector3(.192,.024,.129),"d69853","hex")
			_piece(model,Vector3(0,.042,0),Vector3(.164,.008,.109),"f3d48f","hex")
		"stud":
			_piece(model,Vector3.ZERO,Vector3(.255,.082,.167),"c7c9ae")
			_piece(model,Vector3(0,-.032,0),Vector3(.263,.022,.173),"7d653e")
			for x in [-.061,.061]:
				_piece(model,Vector3(x,.058,0),Vector3(.085,.036,.085),"e7d18e","round")
	return model

func _sync_truck_unit_load(rig: Node3D, units: Array, extended: bool, contact := 0.0) -> bool:
	var bed := rig.find_child("TipBed",true,false) as Node3D
	if bed == null:
		return false
	var group := bed.get_node_or_null("ExtendedLoad") as Node3D
	if group != null and group.get_child_count() != (6 if extended else 3):
		bed.remove_child(group)
		group.queue_free()
		group = null
	if group == null:
		if units.is_empty():
			return true
		group = Node3D.new()
		group.name = "ExtendedLoad"
		bed.add_child(group)
		# The stock bed uses a triangle, not two columns of six small
		# resource icons. All three units sit on the abrasion floor.
		var slots: Array = _vehicle_upgrade.cargo_offsets(6) if extended else [
			Vector3(-.105,.056,.152),Vector3(.105,.056,.194),Vector3(-.010,.056,.382)]
		for j in slots.size():
			var slot := Node3D.new()
			group.add_child(slot)
			slot.position = slots[j]
			slot.set_meta("bed_rest_y",slot.position.y)
			slot.rotation.y = float(j)*0.71
			var ore_chunk := _carry_art.carried("ore")
			slot.add_child(ore_chunk)
			ore_chunk.position.y = .058
			ore_chunk.scale = Vector3.ONE*.66
			ore_chunk.rotation.z = .19 * (1 if j % 2 == 0 else -1)
			var gem := _carry_art.carried("crystal")
			slot.add_child(gem)
			gem.position.y = .104 + .116*.77*(ClassicCrystal.SIZE_FACTOR-1.0)
			gem.scale = Vector3.ONE*.77
			gem.rotation.z = .19
	for j in group.get_child_count():
		var slot := group.get_child(j) as Node3D
		slot.visible = j < units.size()
		# Last accepted load rocks about its grounded edge. A tiny lift
		# preserves lower-edge contact instead of bouncing from the air.
		# Read the saved simulation phase, never integrate wall/frame time.
		var rest:float=slot.get_meta("bed_rest_y")
		if slot.visible and j==units.size()-1 and contact>0.:
			var remaining:=clampf(contact,0.,1.)
			var rock:=remaining*remaining*cos((1.-remaining)*PI*2.35)
			slot.rotation.z=(.39 if j%2==0 else -.39)*rock
			slot.position.y=rest+absf(sin(slot.rotation.z))*.052
		elif slot.rotation.z!=0.:
			slot.rotation.z=0.
			slot.position.y=rest
		if slot.visible:
			slot.get_child(0).visible = units[j] == "ore"
			slot.get_child(1).visible = units[j] == "crystal"
	return true

func set_view_mode(mode: String):
	var key := mode.strip_edges().to_lower()
	if key in ["overview","top_down"]: key = "top"
	if key not in ["top","shoulder","eye"] or key == view_mode: return
	_cancel_right_gesture()
	view_mode = key
	_sync_ice_backs()
	follow_context_changed.emit()
	if key == "top": _cursor_heading_owner = -1
	_follow_snap = true
	_apply_view()

func _surveys_rockfall_landing(sim, target: Vector2i) -> bool:
	return (_visible_kind(sim, target) in ["floor","rubble"] and kinds.get(target,"") in ["floor","rubble"]
		and not sim.structures.has(target) and not sim.roads.has(target) and not sim.construction_sites.has(target))

func active_rockfall_focus(sim) -> Vector2i:
	# Follow authored order, but use live hazards: the HUD can outlast an impact by a frame.
	for source in sim.collapse_sources:
		var hazard: Dictionary = sim.collapse_sources[source]
		if not hazard.warning or hazard.bursts <= 0 or sim.reinforced_walls.has(source):
			continue
		if not _revealed(sim, source) or not _high(sim.cells.get(source, "")):
			continue
		var mark := _collapse_warnings.get(source) as Node3D
		var target: Vector2i = hazard.target
		if is_instance_valid(mark) and mark.get_node("RockfallRunout").is_visible_in_tree() and _surveys_rockfall_landing(sim, target):
			return target
		return source
	return Vector2i(-1, -1)

func focus_radar_cell(cell:Vector2i)->void:
	# A radar click only moves the view. Aim at an actual visible facet of a
	# marked rock, not at the ground underneath the neighbouring tall face.
	if last_sim==null or not kinds.has(cell) or not _revealed(last_sim,cell):return
	focus_cell(cell)
	if kinds[cell] not in ["wall","dirt"] or last_sim.reinforced_walls.has(cell):return
	var middle:=get_viewport().get_visible_rect().get_center()
	var previous_distance:=_pick_distance_sq
	if _pick(middle)!=cell:
		var old_y:=pan.y
		var height:=_wall_height(cell)
		for fraction in [.9,1.,.68]:
			pan.y=height*float(fraction)-center.y
			_fit()
			if _pick(middle)==cell:
				_pick_distance_sq=previous_distance
				return
		# No demonstrated line of sight from this heading. Never turn through
		# fog or steer the player to a different cell just to manufacture one.
		pan.y=old_y
		_fit()
	_pick_distance_sq=previous_distance

func focus_cell(cell: Vector2i, local_extent := 0.0, orbit_override := INF):
	if size_cells == Vector2i.ZERO: return
	camera_navigation_serial+=1
	_manual_pan_chosen=false
	var target := Vector3(clampi(cell.x,0,size_cells.x-1),center.y,clampi(cell.y,0,size_cells.y-1))
	_auto_frame = false
	pan = target - center
	if local_extent > 0.0:
		# A hazard jump must show the landing at a usable scale, including
		# from a wide overview. Keep an existing closer zoom unchanged.
		focus_cells = focus_cells.min(Vector2.ONE * local_extent * zoom)
	if is_finite(orbit_override):
		orbit = orbit_override
		_orbit_chosen = false
	set_view_mode("top")
	_fit()

# Called only by an explicit "К цели" request, never during the simulation
# loop. Preserve a clear player angle if possible; a known headquarters
# behind the near wall needs a real sightline through the opened passage.
func focus_surveyed_goal(cell:Vector2i)->void:
	var initial:=orbit
	var previous:=_pick_distance_sq
	var viewport:=get_viewport().get_visible_rect()
	for offset in [0.,PI/4.,-PI/4.,PI/2.,-PI/2.,3.*PI/4.,-3.*PI/4.,PI]:
		focus_cell(cell,7.,initial+float(offset))
		for y in [.08,.32,.6]:
			for dx in [0.,-.23,.23]:
				var p:=cam.unproject_position(Vector3(cell.x+dx,y,cell.y))
				if viewport.has_point(p) and not _is_crew_pointer_blocked(p) and _pick(p)==cell:
					_pick_distance_sq=previous
					return
	# Do not remove walls or reveal the map to force a view.
	focus_cell(cell,7.,initial)
	_pick_distance_sq=previous

func follow_selected_unit(index: int) -> void:
	if index < 0 or index >= miners.size() or not miners[index].visible or _stowed(index):
		return
	if camera_worker != index:
		follow_context_changed.emit()
		_cursor_heading_owner = -1
	camera_worker = index
	_follow_snap = true
	_apply_view()

func follow_cursor_turn(index: int, left: bool) -> void:
	var yaw := _cursor_heading if _cursor_heading_owner == index else miners[index].rotation.y
	_cursor_heading_owner = index
	_cursor_heading = wrapf(roundf(yaw / (PI * 0.5)) * (PI * 0.5) + (PI * 0.5 if left else -PI * 0.5), -PI, PI)

func retain_follow_cursor_heading(index: int) -> void:
	if _cursor_heading_owner == index: return
	_cursor_heading = miners[index].rotation.y
	_cursor_heading_owner = index

func follow_cursor_direction(index: int) -> Vector2i:
	var yaw := _cursor_heading if _cursor_heading_owner == index else miners[index].rotation.y
	var axis := roundf(yaw / (PI * 0.5)) * (PI * 0.5)
	return Vector2i(roundi(sin(axis)),roundi(cos(axis)))

func cycle_camera_worker():
	if miners.is_empty(): return
	for i in range(1,miners.size()+1):
		var candidate := (camera_worker + i) % miners.size()
		if miners[candidate].visible and not _stowed(candidate):
			camera_worker = candidate
			follow_context_changed.emit()
			_cursor_heading_owner = -1
			_follow_snap = true
			_apply_view()
			return

func _apply_view():
	if view_mode == "top":
		_restore_follow_body_pose()
	else:
		_refresh_job_cutaway()
		_follow_camera()
	for i in range(miners.size()):
		# Do not hide the miner root: visibility there is reserved for fog/selection.
		for child in miners[i].get_children():
			if child is Node3D:
				if view_mode == "eye" and i == camera_worker:
					if not child.has_meta("before_eye"):
						child.set_meta("before_eye",child.visible)
					child.hide()
				elif child.has_meta("before_eye"):
					_restore_eye_part(child,i)
	if view_mode == "top":
		if cam.fov != 38.0:
			_fit()
		_refresh_job_cutaway()
		_refresh_hover()
	else:
		if is_instance_valid(hover): hover.hide()
		for mark in _dock_preview.values(): mark.hide()
		_set_construction_hint()

func _restore_eye_part(part: Node3D, i: int):
	part.remove_meta("before_eye")
	# render() updates suit, cargo and vehicle every tick. For immediate view-mode
	# changes restore the currently applicable visibility instead of stale values.
	if last_sim == null or i >= last_sim.workers.size():
		return
	var worker: Dictionary = last_sim.workers[i]
	var driving: bool = worker.get("vehicle","") in DRIVEABLE
	if part.name == "Suit":
		part.visible = not driving
	elif part.name in ["HandCargo","BatteryCargo","StudCargo","BarrierCargo","Meal"]:
		_sync_worker_cargo(i,worker,last_sim.truck_loading_remaining(worker) if driving and worker.vehicle=="small_truck" else 0.)
	elif fleets.get(i) == part:
		part.visible = driving

func _restore_follow_body_pose() -> void:
	if is_instance_valid(_follow_body):
		_follow_body.rotation.y = _follow_body_pose_yaw
	_follow_body = null

func _follow_camera():
	_restore_follow_body_pose()
	if not is_inside_tree() or miners.is_empty(): return
	camera_worker = clampi(camera_worker,0,miners.size()-1)
	if _stowed(camera_worker):
		var operator := _cargo_carrier_operator(last_sim,camera_worker)
		if operator >= 0: camera_worker = operator
	if not miners[camera_worker].visible or _stowed(camera_worker):
		for i in range(miners.size()):
			if miners[i].visible and not _stowed(i):
				camera_worker = i
				_follow_snap = true
				break
	var miner := miners[camera_worker]
	if not miner.visible: return
	var worker: Dictionary = last_sim.workers[camera_worker]
	if _cursor_heading_owner != camera_worker or (worker.state not in ["idle", "direct_move"] and not (worker.vehicle=="rapid_rider" and worker.state=="rider_manual_move" and worker.get("rider_manual",false))):
		_cursor_heading_owner = -1
	var cursor_heading := _cursor_heading_owner == camera_worker
	var target_yaw := _cursor_heading if cursor_heading else miner.rotation.y
	var yaw_blend := 1.0 - exp(-13.0 * orbit_speed_scale * clampf(get_process_delta_time(), 1.0/120.0, 0.05)) if cursor_heading else 0.22
	_follow_yaw = target_yaw if _follow_snap else lerp_angle(_follow_yaw,target_yaw,yaw_blend)
	var forward := Vector3(sin(_follow_yaw),0,cos(_follow_yaw))
	var right := forward.cross(Vector3.UP)
	var vehicle: String = worker.get("vehicle","")
	var height := 0.67
	match vehicle:
		"granite_grinder": height = 0.76
		"small_digger": height = 0.54
		"small_truck": height = 0.59
		"rapid_rider": height = 0.44
		"cargo_carrier": height = 0.80
	if fleets.has(camera_worker):
		height *= (fleets[camera_worker] as Node3D).scale.y
	var eye := Vector3(miner.position.x,height,miner.position.z)
	if vehicle == "cargo_carrier" and fleets.has(camera_worker):
		var seat := (fleets[camera_worker] as Node3D).find_child("Seat",true,false) as Node3D
		if seat != null: eye = seat.global_position+Vector3.UP*.30
	var where := eye + forward*0.09
	var look := where + forward*2.9 + Vector3.DOWN*0.08
	if view_mode == "shoulder":
		where = eye - forward*1.25 + right*0.39 + Vector3.UP*0.77
		# Prevent the follow camera from swinging through nearby walls or off the board.
		where = _safe_shoulder(eye,where)
		look = eye + forward*1.22 + Vector3.DOWN*0.21
	cam.fov = 68.0 if view_mode == "eye" else 56.0
	cam.near = 0.035
	cam.far = maxf(120.0, size_cells.length()*3.0)
	var blend := 1.0 if _follow_snap else 0.48
	cam.position = cam.position.lerp(where,blend)
	# If lerping around a corner crosses a wall, snap to the safe current position.
	if view_mode == "shoulder" and _camera_blocked(cam.position):
		cam.position = where
	cam.look_at(look)
	refresh_cutaway()
	if cursor_heading and (camera_worker == selected_miner or camera_worker == selected_vehicle):
		# Only the rendered actor follows the turn. Terrain/work heading
		# still drives actions and later views. Backing does not spin the rig.
		_follow_body = miner
		_follow_body_pose_yaw = miner.rotation.y
		miner.rotation.y = _follow_yaw
	_follow_snap = false

func _safe_shoulder(origin: Vector3, desired: Vector3) -> Vector3:
	var previous := origin + Vector3.UP*0.10
	for i in range(1,12):
		var probe := origin.lerp(desired,float(i)/11.0)
		if _camera_blocked(probe): return previous
		previous = probe
	return desired

func _camera_blocked(point: Vector3) -> bool:
	var cell := Vector2i(roundi(point.x),roundi(point.z))
	var kind: String = kinds.get(cell,"")
	return kind in ["","fog"] or (_high(kind) and point.y < _wall_height(cell) + 0.04)

func reset_framing():
	_reset_edge_pan()
	_edge_pointer_seen=false
	_practice_opening_pending = practice_opening_zoom > 1.0
	_cancel_right_gesture()
	_update_keyboard_orbit(0, 0.0)
	_idle_fallback_time = 0.0
	for effect in _arrival_effects:
		if is_instance_valid(effect):
			effect.hide()
			effect.queue_free()
	_arrival_effects.clear()
	for c in _empty_vehicle_arrivals.keys():_clear_empty_arrival(c)
	for index in _land_vehicle_arrivals.keys():_clear_land_vehicle_arrival(index)
	for c in _building_departures.keys():_clear_building_departure(c)
	_clear_departure_shimmers();_clear_mining_visuals();_clear_field_impulses()
	_manual_drop_poses.clear()
	_bat_flock_contacts.clear()
	_bat_panic_poses.clear()
	for worker in _rock_miner_tosses.keys():_clear_rock_miner_toss(worker)
	for span:Node3D in _fence_spans.values():span.queue_free()
	_fence_spans.clear()
	_fence_contacts.clear()
	for index in _freezer_pulses.keys():_clear_freezer_pulse(index)
	_spider_slip_poses.clear()
	set_survey_seam(Vector2i(-1,-1))
	_discovery_pending.clear()
	_clear_discovery_waves()
	# Force a new visual board on restarting even when simulation ref and dimensions match.
	last_sim = null

func _frame_board(sim):
	size_cells = Vector2i(sim.width, sim.height)
	_manual_pan_chosen=false
	_auto_frame = true
	_scroll_zoom_chosen = false
	_orbit_chosen = false
	_revealed_count = -1
	_recalculate_focus(sim)
	center = _target_center
	focus_cells = _target_extent
	pan = practice_opening_pan if _practice_opening_pending else Vector3.ZERO
	zoom = practice_opening_zoom if _practice_opening_pending else 1.0
	orbit = practice_opening_orbit if _practice_opening_pending else CAMERA_ORBIT
	_practice_opening_pending = false
	_practice_zoom_out = false
	_fit()

func _recalculate_focus(sim):
	_target_center = Vector3((sim.width-1)*0.5,0.45,(sim.height-1)*0.5)
	_target_extent = Vector2(size_cells)
	if "fog_enabled" in sim and sim.fog_enabled:
		_revealed_count = sim.revealed.size()
		if _revealed_count > 0:
			var first := true
			var rect := Rect2()
			for revealed_cell in sim.revealed:
				var p := Vector2(revealed_cell)
				rect = Rect2(p,Vector2.ZERO) if first else rect.expand(p)
				first = false
			var point := rect.get_center()
			_target_center = Vector3(point.x,0.45,point.y)
			_target_extent = rect.size + Vector2(2.8,2.8)
			# Discovering one long shoreline need not turn the ordinary work
			# view into a whole-map overview. Derive solely from revealed
			# bounds; pan/wheel/radar still take manual control as before.
			if keep_shore_work_scale:
				var work_extent:=Vector2(15.,13.) if get_viewport().get_visible_rect().size.y<600 else Vector2(13.,11.)
				_target_extent=_target_extent.min(work_extent)

func _update_reveal_framing(sim):
	if not _auto_frame or not ("fog_enabled" in sim and sim.fog_enabled): return
	if sim.revealed.size() != _revealed_count:
		_recalculate_focus(sim)
		if practice_opening_zoom > 1.0 and is_equal_approx(zoom, practice_opening_zoom):
			_practice_zoom_out = true
	if view_mode != "top": return
	if not _practice_zoom_out and center.distance_squared_to(_target_center) < 0.00006 and focus_cells.distance_squared_to(_target_extent) < 0.00006:
		return
	var ease := 1.0 - exp(-maxf(get_process_delta_time(),1.0/120.0)*3.2)
	center = center.lerp(_target_center,ease)
	focus_cells = focus_cells.lerp(_target_extent,ease)
	if _practice_zoom_out:
		zoom = lerpf(zoom, 1.0, ease)
		if zoom - 1.0 < 0.002:
			zoom = 1.0
			_practice_zoom_out = false
	_fit()

func terrain_revision() -> int:
	return _terrain_revision

func refresh_cutaway():
	# Only actual, revealed walls have a cutaway. Unknown rock remains sealed.
	_refresh_job_cutaway()

func _on_viewport_size_changed() -> void:
	if keep_shore_work_scale:
		# A stationary cursor can end up at the new rim when a window is
		# made smaller. Resize itself is not a request for manual panning.
		_edge_pointer_seen = false
		_reset_edge_pan()
		if _auto_frame and last_sim != null:
			_recalculate_focus(last_sim)
	# Manual pan/zoom stays in control. The next normal render eases any
	# automatic target extent change without snapping the player's position.
	_fit()

# Same optical fit as before; expose the distance numerator so touch
# rotation can preserve apparent map scale instead of auto-refitting a
# rectangular cavern each time its heading changes.
func _top_fit_distance(at_orbit:float,viewport_size:Vector2)->float:
	var aspect := viewport_size.x / maxf(1,viewport_size.y)
	var direction := Vector3(sin(at_orbit),top_camera_elevation,cos(at_orbit)).normalized()
	var basis := Basis.looking_at(-direction)
	var h_fov := tan(deg_to_rad(38.0*0.5))
	var extent := focus_cells*0.5
	var distance := 0.0
	for x in [-extent.x,extent.x]:
		for z in [-extent.y,extent.y]:
			for y in [-0.45,2.15]:
				var p := Vector3(x,y,z)
				var depth := p.dot(basis.z)
				distance = maxf(distance,depth + absf(p.dot(basis.x))/(h_fov*aspect*0.91))
				distance = maxf(distance,depth + absf(p.dot(basis.y))/(h_fov*0.78))
	return distance

func _fit(refresh_jobs:=true):
	if not is_inside_tree() or size_cells == Vector2i.ZERO: return
	if view_mode != "top":
		_follow_camera()
		return
	cam.fov = 38.0
	cam.near = 0.06
	var viewport_size := get_viewport().get_visible_rect().size
	var focus := center + pan
	var direction := Vector3(sin(orbit),top_camera_elevation,cos(orbit)).normalized()
	var distance:=_top_fit_distance(orbit,viewport_size)
	# Optical composition only: do not manipulate player pan, orbit or scroll
	# zoom when the pocket opens. Leave extra HUD clearance in short windows.
	var framing := (1.14 if viewport_size.y<600 else 1.26) if frame_scale_for_power_mission else 1.0
	if frame_scale_for_drill_lesson:
		framing = 1.22 if viewport_size.y < 600 else 1.32
	var camera_distance := maxf(3.0,distance / (zoom*framing))
	cam.far = maxf(350.0,camera_distance + size_cells.length()*2.0)
	cam.position = focus + direction * camera_distance
	cam.look_at(focus)
	if refresh_jobs:refresh_cutaway()

func _wall_height(cell: Vector2i) -> float:
	var tile: Node3D = terrain.get(cell)
	if tile == null: return 0.86
	return float(tile.get_meta("pick_height",0.86))*tile.scale.y

func _refresh_job_cutaway():
	if last_sim == null or terrain.is_empty(): return
	var eye := cam.position
	var jobs := {}
	if view_mode == "top":
		for c in last_sim.queued:
			jobs[c] = 0.58
		if buildings.has(selected_structure):
			var structure_bounds: AABB = buildings[selected_structure].bounds
			jobs[selected_structure] = maxf(jobs.get(selected_structure,0.0),clampf(structure_bounds.size.y*0.52,0.42,1.05))
			var refinery_heading:Vector2i=last_sim.structures.get(selected_structure,{}).get("refinery_facing",Vector2i.ZERO)
			if refinery_heading!=Vector2i.ZERO:
				jobs[selected_structure-refinery_heading]=.45
			var super_heading:Vector2i=last_sim.structures.get(selected_structure,{}).get("super_facing",Vector2i.ZERO)
			if super_heading!=Vector2i.ZERO: jobs[selected_structure+last_sim.super_side(super_heading)]=.45
			var shop_heading:Vector2i=last_sim.structures.get(selected_structure,{}).get("workshop_facing",Vector2i.ZERO)
			if shop_heading!=Vector2i.ZERO: jobs[selected_structure+shop_heading]=.70
			var full_heading:Vector2i=last_sim.structures.get(selected_structure,{}).get("full_power_facing",Vector2i.ZERO)
			if full_heading!=Vector2i.ZERO: jobs[selected_structure+last_sim.super_side(full_heading)]=.5
		if selected_miner >= 0 and selected_miner < last_sim.workers.size():
			var crew: Dictionary = last_sim.workers[selected_miner]
			jobs[crew.cell] = 0.61
			if crew.state in ["direct_move","feeding"] and _revealed(last_sim,crew.target):
				jobs[crew.target] = 0.28
		if _command_vehicle_selected() and not _stowed(selected_vehicle):
			var rig: Node3D = fleets[selected_vehicle]
			if rig.is_visible_in_tree() and selected_vehicle < last_sim.workers.size():
				var operator: Dictionary = last_sim.workers[selected_vehicle]
				var pos: Vector2 = operator.get("pos",Vector2(operator.cell))
				var cell := Vector2i(roundi(pos.x),roundi(pos.y))
				var bounds: AABB = rig.get_meta("pick_bounds",AABB())
				var eye_level := clampf(bounds.size.y * absf(rig.scale.y) * 0.55 + rig.position.y,0.34,1.2)
				jobs[cell] = maxf(jobs.get(cell,0.0),snappedf(eye_level,0.10))
				if operator.state in ["direct_move","dozer_clearing","rider_manual_move"] and _revealed(last_sim,operator.target):
					jobs[operator.target] = maxf(jobs.get(operator.target,0.0),0.28)
		if "construction_sites" in last_sim:
			for c in last_sim.construction_sites:
				jobs[c] = 0.34
		for worker in last_sim.workers:
			if worker.get("state","") in ["digging","reinforcing","repairing","training_engineer","training_driver","training_sailor","training_geologist","training_pilot","training_explosives"]:
				jobs[worker.cell] = 0.58
				var target: Vector2i = worker.get("target",Vector2i(-1,-1))
				if target != Vector2i(-1,-1): jobs[target] = 0.58
	var signature := hash([_terrain_revision,view_mode,jobs,eye.snapped(Vector3(0.08,0.08,0.08))])
	if signature == _wall_cutaway_signature: return
	_wall_cutaway_signature = signature
	var needed := {}
	for cell in jobs:
		if not terrain.has(cell) or kinds.get(cell) == "fog": continue
		var point := Vector3(cell.x,jobs[cell],cell.y)
		var ray := (eye-point).normalized()
		for x in range(-2,3):
			for z in range(-2,3):
				if x == 0 and z == 0: continue
				var c: Vector2i = cell + Vector2i(x,z)
				if jobs.has(c) or not _high(kinds.get(c,"")): continue
				var tile: Node3D = terrain[c]
				var height := float(tile.get_meta("pick_height",0.86))
				var box := AABB(Vector3(c.x-0.47,0,c.y-0.47),Vector3(0.94,height,0.94))
				var hit: Variant = box.intersects_ray(point,ray)
				if hit == null or point.distance_squared_to(hit) >= point.distance_squared_to(eye): continue
				var top := clampf(hit.y-0.105,0.53,0.95)
				if top < height-0.06: needed[c] = minf(needed.get(c,height),top)
	for c in _wall_cutaway:
		if not needed.has(c) and terrain.has(c):
			terrain[c].scale.y = 1.0
	for c in needed:
		var tile: Node3D = terrain[c]
		tile.scale.y = float(needed[c])/float(tile.get_meta("pick_height",0.86))
	_wall_cutaway = needed

func _pick(screen: Vector2) -> Vector2i:
	_pick_distance_sq = INF
	if view_mode != "top" or size_cells == Vector2i.ZERO: return Vector2i(-1,-1)
	var origin := cam.project_ray_origin(screen)
	var ray := cam.project_ray_normal(screen)
	if absf(ray.y) < 0.001: return Vector2i(-1,-1)
	var pos: Vector3 = origin - ray*(origin.y/ray.y)
	var floor_cell := Vector2i(roundi(pos.x),roundi(pos.z))
	var best := floor_cell if kinds.has(floor_cell) else Vector2i(-1,-1)
	var nearest := origin.distance_squared_to(pos) if kinds.has(floor_cell) else INF
	# Walk the elevated sightline rather than guessing a fixed number of tiles
	# around the ground point: low cameras can see a tall face far behind it.
	var trace := Vector2(ray.x,ray.z)*(-3.2/absf(ray.y))
	var steps := clampi(ceili(trace.length()/0.68),1,64)
	var search_step := trace / steps
	var sample := Vector2(pos.x,pos.z)
	var candidates := {}
	for i in range(steps+1):
		var anchor := Vector2i(roundi(sample.x),roundi(sample.y))
		for x in range(-1,2):
			for z in range(-1,2):
				candidates[anchor+Vector2i(x,z)] = true
		sample += search_step
	for c in candidates:
		var kind: String = kinds.get(c,"")
		var pivot := Vector3(c.x,0,c.y)
		if _shore_grade_snapshot.has(c):
			var ground_hit=CAVERN_ART.Shore.hit(_shore_grade_snapshot[c],origin-pivot,ray)
			if ground_hit!=null and origin.distance_squared_to(pivot+ground_hit)<nearest:
				best=c;nearest=origin.distance_squared_to(pivot+ground_hit)
		elif kind == "rubble":
			var rubble: Node3D = terrain[c]
			var bounds := AABB(pivot+Vector3(-0.49,0,-0.49),Vector3(0.98,float(rubble.get_meta("pick_height",0.20)),0.98))
			var hit = bounds.intersects_ray(origin,ray)
			if hit != null and origin.distance_squared_to(hit) < nearest:
				best = c
				nearest = origin.distance_squared_to(hit)
		elif kind in ["","fog"]:
			# Cap cells can occlude known targets, but are never selectable themselves.
			var ridge := UNKNOWN_CAP_ART.height_at(c.x,c.y) + 0.11
			var cap_hit = AABB(pivot+Vector3(-0.5,-0.16,-0.5),Vector3(1.0,ridge+0.16,1.0)).intersects_ray(origin,ray)
			if cap_hit != null and origin.distance_squared_to(cap_hit) < nearest:
				best = Vector2i(-1,-1)
				nearest = origin.distance_squared_to(cap_hit)
		elif _high(kind):
			var top := _wall_height(c)
			var bounds := AABB(pivot+Vector3(-0.49,0,-0.49),Vector3(0.98,top,0.98))
			var hit = bounds.intersects_ray(origin,ray)
			if hit != null and origin.distance_squared_to(hit) < nearest:
				best = c
				nearest = origin.distance_squared_to(hit)
			if _wall_armor.has(c):
				var openings: int = _wall_armor[c].faces
				for i in range(4):
					if not openings & (1 << i): continue
					var dir := ADJACENT[i]
					var at := pivot + Vector3(dir.x*0.59,top*0.44,dir.y*0.59)
					var cage := Vector3(0.23,top*0.86,0.90) if dir.x != 0 else Vector3(0.90,top*0.86,0.23)
					hit = AABB(at-cage*0.5,cage).intersects_ray(origin,ray)
					if hit != null and origin.distance_squared_to(hit) < nearest:
						best = c
						nearest = origin.distance_squared_to(hit)
			if kind == "crystal" or kind == "ore":
				var vein := AABB(pivot+Vector3(-0.32,top,-0.17),Vector3(0.65,(0.55 if kind == "crystal" else 0.19)*float(terrain[c].scale.y),0.39))
				hit = vein.intersects_ray(origin,ray)
				if hit != null and origin.distance_squared_to(hit) < nearest:
					best = c
					nearest = origin.distance_squared_to(hit)
		elif _recharge_nodes.has(c):
			var seam_bounds := AABB(pivot+Vector3(-0.38,0,-0.36),Vector3(0.76,0.69,0.72))
			var hit = seam_bounds.intersects_ray(origin,ray)
			if hit != null and origin.distance_squared_to(hit) < nearest:
				best = c
				nearest = origin.distance_squared_to(hit)
		elif buildings.has(c):
			var bounds: AABB = buildings[c].bounds
			bounds.position += pivot
			var hit = bounds.intersects_ray(origin,ray)
			if hit != null and origin.distance_squared_to(hit) < nearest:
				best = c
				nearest = origin.distance_squared_to(hit)
	_pick_distance_sq = nearest
	return best if kinds.get(best) != "fog" else Vector2i(-1,-1)

func _command_vehicle_selected() -> bool:
	return fleets.has(selected_vehicle) and fleets[selected_vehicle].get_meta("vehicle","") in ["small_truck","small_digger","granite_grinder","hover_scout","tunnel_scout","loader_dozer","rapid_rider","cargo_carrier","chrome_crusher","small_laser_cutter","large_laser_cutter"]

func _pick_vehicle(screen: Vector2, obstacle_distance_sq: float, obstacle_cell: Vector2i, aim_exit := false) -> int:
	if (not allow_vehicle_pick and not aim_exit) or view_mode != "top":
		return -1
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	var nearest := INF
	var choice := -1
	for index in fleets:
		var rig: Node3D = fleets[index]
		if _stowed(index) or not rig.is_visible_in_tree() or not rig.get_meta("vehicle","") in ["small_truck","small_digger","granite_grinder","hover_scout","tunnel_scout","loader_dozer","rapid_rider","cargo_carrier","chrome_crusher","small_laser_cutter","large_laser_cutter"]:
			continue
		var bounds: AABB = rig.get_meta("pick_bounds",AABB())
		var local_ray := rig.global_basis.inverse()*direction
		var hit: Variant = bounds.intersects_ray(rig.to_local(origin),local_ray)
		if hit == null:
			continue
		var distance := origin.distance_squared_to(rig.to_global(hit))
		# A pad's broad bounds include the empty space between its towers,
		# where its newly teleported vehicle is visibly parked.
		var pad_shared: bool = buildings.has(obstacle_cell) and buildings[obstacle_cell].kind in ["teleport_pad","super_teleport"] and last_sim.workers[index].cell == obstacle_cell
		if distance < nearest and (distance < obstacle_distance_sq or pad_shared):
			nearest = distance
			choice = index
	return choice

func _pick_parked_vehicle(screen: Vector2, obstacle_distance_sq: float, obstacle_cell: Vector2i) -> Vector2i:
	if not allow_vehicle_pick or view_mode != "top" or parked.is_empty():
		return Vector2i(-1,-1)
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	var nearest := INF
	var choice := Vector2i(-1,-1)
	for cell in parked:
		var rig: Node3D = parked[cell]
		if not rig.is_visible_in_tree():
			continue
		var bounds: AABB = rig.get_meta("pick_bounds",AABB())
		if not bounds.has_volume():
			continue
		var hit: Variant = bounds.intersects_ray(rig.to_local(origin),rig.global_basis.inverse()*direction)
		if hit == null:
			continue
		var distance := origin.distance_squared_to(rig.to_global(hit))
		var shares_pad: bool = buildings.has(cell) and buildings[cell].kind in ["teleport_pad","super_teleport"] and (cell==obstacle_cell or (last_sim.parked_vehicles.get(cell,{}).get("on_super_pad",false) and last_sim.geology_apron_owner(obstacle_cell)==cell))
		if distance < nearest and (distance < obstacle_distance_sq or shares_pad):
			nearest = distance
			choice = cell
	return choice

func _pick_unclaimed_carrier(screen: Vector2, obstacle_distance_sq: float) -> Vector2i:
	if not allow_vehicle_pick or not is_instance_valid(_unclaimed_carrier) or not _unclaimed_carrier.is_visible_in_tree():
		return Vector2i(-1,-1)
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	var bounds: AABB = _unclaimed_carrier.get_meta("pick_bounds",AABB())
	var hit: Variant = bounds.intersects_ray(_unclaimed_carrier.to_local(origin),_unclaimed_carrier.global_basis.inverse()*direction)
	if hit != null and origin.distance_squared_to(_unclaimed_carrier.to_global(hit)) < obstacle_distance_sq:
		return _unclaimed_carrier.get_meta("site")
	return Vector2i(-1,-1)

func _pick_miner(screen: Vector2, obstacle_distance_sq: float, only_index := -1) -> int:
	if last_sim == null or not allow_vehicle_pick or view_mode != "top":
		return -1
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	var nearest := obstacle_distance_sq
	var choice := -1
	# A tight local bound intentionally excludes the floating badges and cargo.
	var bounds := AABB(Vector3(-0.25,0.025,-0.195),Vector3(0.50,0.73,0.39))
	for i in miners.size():
		if only_index >= 0 and i != only_index:
			continue
		var miner := miners[i]
		if not miner.is_visible_in_tree() or i >= last_sim.workers.size() or not str(last_sim.workers[i].vehicle).is_empty():
			continue
		var hit: Variant = bounds.intersects_ray(miner.to_local(origin),miner.global_basis.inverse()*direction)
		if hit == null: continue
		var distance := origin.distance_squared_to(miner.to_global(hit))
		if distance < nearest:
			nearest = distance
			choice = i
	return choice

func update_dock_preview() -> void:
	if view_mode == "top":
		_refresh_hover()

func _refresh_hover():
	if not is_inside_tree() or not is_instance_valid(hover): return
	var c := _pick(last_mouse)
	_sync_field_tip(c)
	for mark in _dock_preview.values(): mark.hide()
	if dock_preview_enabled and last_sim != null and kinds.has(c) and _revealed(last_sim,c):
		_set_construction_hint()
		hover.hide()
		var layout: Dictionary = last_sim.preview_dock_footprint(c,dock_preview_facing)
		var land: Vector2i = layout.get("land",c-dock_preview_facing)
		var berth: Vector2i = layout.get("berth",c+dock_preview_facing)
		_show_dock_cell("valid" if bool(layout.get("valid",false)) else "invalid",c)
		_show_dock_cell("land",land)
		_show_dock_cell("berth",berth)
		return
	if not single_cell_placement_mode.is_empty():
		hover.hide()
		if orbit_input_blocked or not is_visible_in_tree() or last_sim == null or not get_viewport().get_visible_rect().has_point(last_mouse) or get_viewport().gui_get_hovered_control() != null:
			_set_construction_hint()
			return
		var geo: bool = single_cell_placement_mode == "geological_center"
		var refinery:bool=single_cell_placement_mode=="ore_refinery"
		var super_pad:=single_cell_placement_mode=="super_teleport"
		var workshop:=single_cell_placement_mode=="upgrade_station"
		var full_power:=single_cell_placement_mode=="power_station" and full_power_preview
		var full_pad:=single_cell_placement_mode in ["teleport_pad","support_station"] and full_pad_preview
		var geo_heading := dock_preview_facing
		if full_pad: geo_heading=last_sim.construction_sites.get(c,last_sim.structures.get(c,{})).get("support_facing" if single_cell_placement_mode=="support_station" else "pad_facing",geo_heading)
		if full_power:
			c=last_sim.experimental_plant_body_owner(c)
			geo_heading=last_sim.construction_sites.get(c,last_sim.structures.get(c,{})).get("full_power_facing",geo_heading)
		if geo:
			c=last_sim.geology_apron_owner(c)
			geo_heading=last_sim.construction_sites.get(c,last_sim.structures.get(c,{})).get("geo_facing",geo_heading)
		if super_pad:
			c=last_sim.geology_apron_owner(c)
			geo_heading=last_sim.construction_sites.get(c,last_sim.structures.get(c,{})).get("super_facing",geo_heading)
		if refinery:
			c=last_sim.refinery_back_owner(c)
			geo_heading=last_sim.construction_sites.get(c,last_sim.structures.get(c,{})).get("refinery_facing",geo_heading)
		var placement: Dictionary = last_sim.single_cell_placement_preview(c, single_cell_placement_mode,geo_heading if geo or refinery or super_pad or workshop or full_power or full_pad else Vector2i.ZERO)
		var role := str(placement.get("role",""))
		var reason := str(placement.get("reason",""))
		var plant: bool = single_cell_placement_mode == "power_station" and last_sim.has_meta(&"experimental_plant_facing")
		if not role.is_empty() and plant:
			var facing: Vector2i = last_sim.get_meta(&"experimental_plant_facing")
			var body: Array[Vector2i] = last_sim.experimental_plant_body(c,facing)
			if _revealed(last_sim,c+facing) and _revealed(last_sim,body[0]) and _revealed(last_sim,body[1]):
				_show_dock_cell("land" if role == "valid" else role,c,"plant-entry")
				_show_dock_cell(role,body[0],"plant-main")
				_show_dock_cell(role,body[1],"plant-side")
			else:
				placement = {}
				reason = ""
		elif not role.is_empty() and full_pad:
			_show_dock_cell(role,c,"pad-main")
			if _revealed(last_sim,c+geo_heading):_show_dock_cell("land" if role=="valid" else role,c+geo_heading,"pad-entry")
		elif not role.is_empty() and full_power:
			_show_dock_cell(role,c,"full-power-main")
			_show_dock_cell(role,c+last_sim.super_side(geo_heading),"full-power-bank")
			_show_dock_cell("land" if role=="valid" else role,c+geo_heading,"full-power-entry")
		elif not role.is_empty() and workshop:
			_show_dock_cell(role,c,"workshop-main")
			_show_dock_cell("land" if role=="valid" else role,c+geo_heading,"workshop-bay")
		elif not role.is_empty() and super_pad:
			var side:Vector2i=c+last_sim.super_side(geo_heading)
			_show_dock_cell(role,c,"super-main")
			_show_dock_cell(role,side,"super-side")
			_show_dock_cell("land" if role=="valid" else role,c+geo_heading,"super-entry")
			_show_dock_cell("land" if role=="valid" else role,side+geo_heading,"super-entry-side")
		elif not role.is_empty() and refinery:
			_show_dock_cell(role,c,"refinery-main")
			_show_dock_cell(role,c-geo_heading,"refinery-press")
			_show_dock_cell("land" if role=="valid" else role,c+geo_heading,"refinery-entry")
		elif not role.is_empty() and geo:
			_show_dock_cell(role,c,"geo-main")
			_show_dock_cell("land" if role=="valid" else role,c+geo_heading,"geo-apron")
		elif not role.is_empty():
			_show_dock_cell(role,c)
		if refinery and role == "valid":
			_set_construction_hint("Переработчик руды: можно строить.", true)
		else:
			_set_construction_hint(str(placement.get("short_reason",reason)))
		return
	_set_construction_hint()
	hover.visible = kinds.has(c)
	hover.position = Vector3(c.x,_marker_height(c),c.y)

# Read the simulation's last resolved graph. No route search, no hidden node lookup.
func _field_grid_status(c:Vector2i,building:Dictionary)->String:
	if building.get("manual_off",false):return "Выкл. вручную"
	if int(building.get("integrity",100))<50:return "Повреждено: нужен ремонт"
	if not last_sim._connected.has(c):return "Вне сети"
	if building.get("powered",last_sim.roads.get(c,false)):return "Есть питание"
	if "resource_priority" in last_sim and last_sim.resource_priority.has("frozen_grid_reserve") and last_sim.crystals==0:return "Нет питания: склад пуст"
	return "В сети, нет питания"

# The PC unit overview appears briefly under the pointer, never overhead.
# Only this visible miner's current record is read. No route or fog query.
func set_worker_names(names:Dictionary)->void:
	_worker_names=names.duplicate()
	_hide_field_tip()

func _unit_overview(index:int)->String:
	var w:Dictionary=last_sim.workers[index]
	var lines:PackedStringArray=["ЛКМ · Шахтёр %d"%(index+1)]
	if _worker_names.has(index):lines.append("Имя: "+str(_worker_names[index]))
	var tool_names={"drill":"Бур","shovel":"Лопата","hammer":"Молоток","spanner":"Ключ","freezer":"Заморозка","pusher":"Толкатель","sonic":"Отпугиватель","light_guard":"Световой луч"}
	var tools:PackedStringArray=[]
	for tool in w.get("tools",[]):
		if tool_names.has(tool):tools.append(tool_names[tool])
	if w.has("belt_level"):lines.append("Пояс: %d/%d"%[tools.size(),2+int(w.belt_level)])
	if w.has("tools"):
		if tools.is_empty():lines.append("Инструменты: нет")
		else:
			lines.append("Инструменты: "+", ".join(tools.slice(0,3)))
			if tools.size()>3:lines.append("  "+", ".join(tools.slice(3)))
	if "light_guard" in w.get("tools",[]):lines.append("Световой луч: 0/1" if w.get("light_guard_spent",false) else "Световой луч: 1/1")
	var names={"engineer":"Инженер","driver":"Водитель","sailor":"Моряк","pilot":"Пилот","geologist":"Геолог","explosives_expert":"Взрывник"}
	var roles:PackedStringArray=[]
	for flag in names:
		if w.get(flag,false):roles.append(names[flag])
	lines.append("Навыки: "+(", ".join(roles.slice(0,3)) if not roles.is_empty() else "—"))
	if roles.size()>3:lines.append("  "+", ".join(roles.slice(3)))
	lines.insert(1+int(_worker_names.has(index)),"Сейчас: "+WorkerActivity.describe(last_sim,w,index))
	return "\n".join(lines)

# PC Building Maintenance: briefly hover a surveyed building to see its
# actual name and upgrade tier; the existing immediate power cue stays primary.
func _building_overview(building:Dictionary)->String:
	var kind:String=building.kind
	var name:String="Склад инструментов" if kind=="tool_store" else str(last_sim.BUILDINGS.get(kind,"Здание"))
	if building.has("level"):name+=" · ур. %d"%int(building.level)
	if building.get("integrity",100)<100:name+="\nПрочность: %d%%"%int(building.integrity)
	return name

func _sync_field_tip(c:Vector2i)->void:
	if not field_hints_enabled:
		return
	var rect := get_viewport().get_visible_rect()
	if not _edge_pointer_seen or not allow_vehicle_pick or not is_visible_in_tree() or view_mode!="top" or animation_paused or orbit_input_blocked or _right_held or _crew_box_pending or last_sim==null or last_sim.finished or last_sim.failed or not rect.has_point(last_mouse) or not kinds.has(c) or not _revealed(last_sim,c) or get_viewport().gui_get_hovered_control()!=null or Input.is_key_pressed(KEY_SHIFT) or _is_crew_pointer_blocked(last_mouse):
		_hide_field_tip()
		return
	# On a stationary pointer sample moving figures at most 10 times/second.
	# Camera and cursor movement and queued/selected changes resolve immediately.
	var now := Time.get_ticks_msec()
	# A stationary cursor should reflect the current physical reserve on
	# the very frame a crystal batch falls, not after the hover throttle.
	var reserve_left:int=last_sim.staged_seam_remaining(c) if kinds[c] in ["crystal","ore"] and last_sim.staged_seam_material(c)==kinds[c] else 0
	var state := ((selected_miner+2)*8 + int(last_sim.queued.has(c))*2 + int(selected_vehicle>=0))*5+reserve_left
	if last_mouse==_tip_position and c==_tip_cell and state==_tip_state and cam.global_transform==_tip_cam and now<_tip_due:return
	_tip_due=now+100;_tip_position=last_mouse;_tip_cell=c;_tip_cam=cam.global_transform;_tip_state=state
	var info := ""
	var muted := false
	var vehicle_hit:bool=_pick_vehicle(last_mouse,_pick_distance_sq,c)>=0 or parked.has(_pick_parked_vehicle(last_mouse,_pick_distance_sq,c)) or kinds.has(_pick_unclaimed_carrier(last_mouse,_pick_distance_sq))
	var unit:int=-1 if vehicle_hit else _pick_miner(last_mouse,_pick_distance_sq)
	if unit!=_tip_unit_index:
		_tip_unit_index=unit;_tip_unit_since=now
	var building_cell:=c if not vehicle_hit and unit<0 and last_sim.structures.has(c) else Vector2i(-1,-1)
	if building_cell!=_tip_building_cell:
		_tip_building_cell=building_cell;_tip_building_since=now
	if vehicle_hit:
		info="ЛКМ · Техника"
	elif unit>=0:
		info=_unit_overview(unit) if now-_tip_unit_since>=UNIT_OVERVIEW_DELAY_MS else "ЛКМ · Шахтёр"
	elif last_sim.construction_sites.has(c):
		var needs:Vector3i=last_sim.site_remaining_materials(c)
		info="Оплачено · нужна готовая секция со склада · ЛКМ" if last_sim.construction_sites[c].get("portable_fence",false) else "Стройка · осталось: Р %d · Б %d · ЭК %d · ЛКМ"%[needs.x,needs.y,needs.z]
	elif last_sim.structures.has(c):
		var building:Dictionary=last_sim.structures[c]
		info="ЛКМ · Осмотреть"
		# The store is the network root; it is not evidence that the branch has power.
		if c!=last_sim.base:
			info+=" · "+_field_grid_status(c,building)
			muted=not bool(building.get("powered",false))
		if now-_tip_building_since>=UNIT_OVERVIEW_DELAY_MS:
			info=_building_overview(building)+"\n"+info
	elif last_sim.queued.has(c):
		info="ЛКМ · Отменить задание"
		if allow_drill_helper_pick and last_sim.may_try_drill_helper(c):
			info+="\nShift+ЛКМ · Помощник с другой стороны"
	elif c in last_sim.pending_wall_braces():
		info="Укрепление в очереди · H, ЛКМ отмена"
		muted=true
	elif last_sim.has_meta(&"drill_relay") or (not last_sim.allowed_modes.is_empty() and not last_sim.allowed_modes.has("dig")) or last_sim.recharge_cells.has(c) or last_sim.construction_sites.has(c):
		info=""
	elif kinds[c] in ["dirt","wall","ore","crystal","hard_rock","rubble"]:
		if last_sim._wall_being_reinforced(c):info="Идёт укрепление";muted=true
		elif kinds[c]=="rubble":info="ЛКМ · Назначить расчистку"
		elif kinds[c]=="hard_rock":info="ЛКМ · Задание для техники"
		else:info="ЛКМ · Назначить бурение"
	elif kinds[c]=="solid_rock":
		info="Непробиваемая порода";muted=true
	elif selected_miner>=0 and selected_miner<last_sim.workers.size() and selected_vehicle<0:
		if kinds[c] in ["water","lava"]:info="Пешком нельзя";muted=true
		elif kinds[c] in ["floor","base"]:
			var worker:Dictionary=last_sim.workers[selected_miner]
			if worker.state in ["idle","direct_move"] and worker.cargo.is_empty() and not worker.get("ferry_passenger",false):
				info="ПКМ · Задать путь"
	if terrain_context_enabled and not (terrain_context_legacy_road and last_sim.roads.has(c)) and not vehicle_hit and unit<0 and not last_sim.terrain_card(c).is_empty():
		info="ЛКМ · Карточка участка"
		if allow_drill_helper_pick and last_sim.may_try_drill_helper(c):
			info+="\nShift+ЛКМ · Помощник с другой стороны"
	if not vehicle_hit and unit<0 and reserve_left>0:
		var reserve:=("Жила энергокристаллов" if kinds[c]=="crystal" else "Рудная жила")+" · осталось %d из 4"%reserve_left
		if last_sim.northwest_seam_cut_off(c):
			info="Лава закрыла рабочую площадку.";muted=true
		if reserve_left==1 and last_sim.resource_priority.get("lava_pocket_seam",Vector2i(-1,-1))==c:
			reserve+="\nСильный жар: последняя порция откроет полость."
		info=reserve if info.is_empty() else reserve+"\n"+info
	if not vehicle_hit and unit<0 and kinds[c]=="rubble" and _personal_rubble_gesture_available():
		info+="\nCtrl+ПКМ · Личная расчистка" if not info.is_empty() else "Ctrl+ПКМ · Личная расчистка"
	if not vehicle_hit and unit<0 and _slug_holes.has(c) and not last_sim.piles.has(c) and (info.is_empty() or info=="ПКМ · Задать путь"):
		info="Нора слизня · стройка запрещена." if info.is_empty() else "Нора слизня · "+info
	# Keep unit/vehicle clicks and any real movement or job command primary.
	if last_sim.roads.has(c) and not last_sim.structures.has(c) and not last_sim.construction_sites.has(c) and not last_sim.queued.has(c) and (info.is_empty() or info=="ПКМ · Задать путь"):
		var status:=_field_grid_status(c,{})
		info=("Энергопуть" if info.is_empty() else info)+" · "+status
		muted=not bool(last_sim.roads[c])
	# A pile can still be on the ground while its units belong to a real
	# site. Hover-only; never add persistent overhead markers or replace
	# another miner/vehicle's existing interaction.
	if not vehicle_hit and unit<0 and last_sim.piles.has(c):
		var held:Vector2i=last_sim.field_site_hold(c)
		if held!=Vector2i.ZERO:
			var note:="На стройку: руда %d · ЭК %d"%[held.x,held.y]
			info=note if info.is_empty() else info+"\n"+note
	if info.is_empty():_field_tip.hide();return
	if _field_tip.text!=info:_field_tip.text=info;_field_tip.reset_size()
	_field_tip.modulate=Color("#ffcc94") if muted else Color("#bcf0da")
	var pos:=last_mouse+Vector2(16,18)
	if pos.x+_field_tip.size.x>rect.end.x-3:pos.x=last_mouse.x-_field_tip.size.x-10
	if pos.y+_field_tip.size.y>rect.end.y-3:pos.y=last_mouse.y-_field_tip.size.y-8
	_field_tip.position=pos.clamp(Vector2(2,2),(rect.end-_field_tip.size-Vector2(3,3)).max(Vector2(2,2))).round()
	_field_tip.show()

func _hide_field_tip()->void:
	if is_instance_valid(_field_tip):_field_tip.hide()
	_tip_due=0;_tip_unit_index=-1;_tip_unit_since=0;_tip_building_cell=Vector2i(-1,-1);_tip_building_since=0

func _set_construction_hint(reason := "", allowed := false) -> void:
	if _construction_hint_text == reason and _construction_hint_allowed == allowed:
		return
	_construction_hint_text = reason
	_construction_hint_allowed = allowed
	construction_hint_changed.emit(reason, allowed)

func _clear_construction_hover() -> void:
	_hide_field_tip()
	last_mouse = Vector2(-100,-100)
	_set_construction_hint()

func _show_dock_cell(role: String, cell: Vector2i, slot := "") -> void:
	if not kinds.has(cell) or not _revealed(last_sim,cell): return
	var key := role if slot.is_empty() else slot + ":" + role
	if not _dock_preview.has(key):
		var tint: String = {"valid":"7ef3cf","invalid":"ff7658","land":"ffc650","berth":"74d7ff"}[role]
		_dock_preview[key] = _frame(tint)
	var mark: Node3D = _dock_preview[key]
	mark.position = Vector3(cell.x,_marker_height(cell),cell.y)
	mark.show()

func _marker_height(c: Vector2i) -> float:
	var kind: String = kinds.get(c,"")
	if _high(kind):
		return _wall_height(c) + 0.038
	if _shore_grade_snapshot.has(c):return CAVERN_ART.Shore.height(_shore_grade_snapshot[c],Vector2.ZERO)+.035
	if kind == "rubble": return float(terrain[c].get_meta("pick_height",0.20))+0.031
	return 0.061

func _pan_pixels(delta: Vector2):
	var midpoint := get_viewport().get_visible_rect().size * 0.5
	var origin := cam.global_position
	var ray_from := cam.project_ray_normal(midpoint)
	var ray_to := cam.project_ray_normal(midpoint + delta)
	if absf(ray_from.y) < 0.001 or absf(ray_to.y) < 0.001: return
	var shift := ray_from * (origin.y / ray_from.y) - ray_to * (origin.y / ray_to.y)
	var focus := center + pan + shift
	focus.x = clampf(focus.x,-0.5,size_cells.x-0.5)
	focus.z = clampf(focus.z,-0.5,size_cells.y-0.5)
	if not (center+pan).is_equal_approx(focus):
		_manual_pan_chosen=true
		camera_navigation_serial+=1
	_auto_frame = false
	pan = focus - center
	_fit()

# The old zoom/orbit fields supply the lens and heading; retain them even
# if a deliberate pan used the authored opening lens without scrolling.
func manual_top_focus()->Dictionary:
	if view_mode!="top" or not _manual_pan_chosen:return {}
	return {"at":center+pan,"extent":focus_cells}

func restore_manual_top_focus(spot:Dictionary)->void:
	_auto_frame=false
	_manual_pan_chosen=true
	focus_cells=spot.extent
	pan=Vector3(spot.at)-center
	_fit()

func manual_top_orbit() -> float:
	return orbit if view_mode=="top" and (_orbit_chosen or _manual_pan_chosen) else INF

func restore_manual_top_orbit(saved: float) -> void:
	orbit=saved
	_orbit_chosen=true
	_fit()

func manual_top_zoom() -> float:
	return zoom if view_mode == "top" and (_scroll_zoom_chosen or _manual_pan_chosen) else 0.0

func restore_manual_top_zoom(saved_zoom: float) -> void:
	_zoom_scale(saved_zoom / zoom)
	_scroll_zoom_chosen = true

func _zoom_scale(factor: float):
	_auto_frame = false
	var next_zoom := clampf(zoom * factor,0.45 if keep_shore_work_scale else 0.7,3.0)
	if not is_equal_approx(zoom,next_zoom):camera_navigation_serial+=1
	_scroll_zoom_chosen = _scroll_zoom_chosen or not is_equal_approx(zoom,next_zoom)
	zoom = next_zoom
	_fit()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or view_mode!="top" or animation_paused or orbit_input_blocked or get_viewport().gui_get_hovered_control()!=null:_hide_field_tip()
	elif (_tip_unit_index>=0 or _tip_building_cell!=Vector2i(-1,-1)) and Time.get_ticks_msec()>=_tip_due:
		# A stationary cursor must still finish the short overview dwell even
		# on a frame where the simulation/world is otherwise unchanged.
		_sync_field_tip(_pick(last_mouse))
	var direction := 0
	var can_orbit := visible and not orbit_input_blocked and view_mode == "top" and get_window().has_focus()
	if can_orbit and not get_viewport().gui_get_focus_owner() is LineEdit:
		direction = int(Input.is_physical_key_pressed(KEY_Q)) - int(Input.is_physical_key_pressed(KEY_E))
	# A release over the HUD is consumed before it can reach _unhandled_input.
	if _right_held and (not can_orbit or not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		_cancel_right_gesture()
	_update_keyboard_orbit(direction, delta)
	var cursor:=get_viewport().get_mouse_position()
	var busy:=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
	_tick_edge_pan(cursor,delta,not touch_enabled and can_orbit and not get_viewport().gui_get_focus_owner() is LineEdit,busy or get_viewport().gui_get_hovered_control()!=null)

func _reset_edge_pan()->void:
	_edge_age=0.
	_edge_vector=Vector2.ZERO

# Displacement integral with a smooth acceleration ramp, so 30/60/120 fps
# do not change the distance. Units are fractions of viewport short side.
static func _edge_travel(held:float)->float:
	var travel:=maxf(0.,held-EDGE_PAN_DWELL)
	var q:=clampf(travel/EDGE_PAN_RAMP,0.,1.)
	return EDGE_PAN_START*travel+(EDGE_PAN_MAX-EDGE_PAN_START)*(EDGE_PAN_RAMP*q*q*q*(1.-q*.5)+maxf(0.,travel-EDGE_PAN_RAMP))

func _tick_edge_pan(pointer:Vector2,delta:float,window_active:bool,buttons_down:bool)->void:
	var rect:=get_viewport().get_visible_rect()
	if not edge_pan_enabled or not visible or not window_active or not _edge_pointer_seen or not rect.has_point(pointer) or orbit_input_blocked or animation_paused or view_mode!="top" or size_cells==Vector2i.ZERO or buttons_down or _right_held or _crew_box_pending or _is_crew_pointer_blocked(pointer):
		_reset_edge_pan()
		return
	var short_side:=minf(rect.size.x,rect.size.y)
	var rim:=clampf(short_side*.025,9.,20.)
	var left:=pointer-rect.position
	var right:=rect.end-pointer
	var intent:=Vector2(float(right.x<rim)-float(left.x<rim),float(right.y<rim)-float(left.y<rim))
	if intent.is_zero_approx():
		_reset_edge_pan()
		return
	if intent!=_edge_vector:
		_edge_vector=intent
		_edge_age=0.
	var before:=_edge_age
	_edge_age+=clampf(delta,0.,.10)
	var pixels:=(_edge_travel(_edge_age)-_edge_travel(before))*short_side
	if pixels>.00001:
		_pan_pixels(intent.normalized()*pixels)
		last_mouse=pointer
		_refresh_hover()

func _update_keyboard_orbit(direction: int, delta: float) -> void:
	if direction == 0 or direction != _orbit_key_direction:
		_orbit_hold_age = 0.0
		_orbit_key_direction = direction
	if direction == 0:
		return
	var before := _orbit_hold_age
	_orbit_hold_age += maxf(0.0, delta)
	var rotating_time := maxf(0.0, _orbit_hold_age - maxf(before, CAMERA_KEY_HOLD_DELAY))
	if rotating_time > 0.0:
		_rotate_orbit(float(direction) * CAMERA_KEY_RATE * rotating_time * orbit_speed_scale)

func _rotate_orbit(angle: float) -> void:
	if not is_zero_approx(angle):
		_orbit_chosen=true
		camera_navigation_serial+=1
	orbit = wrapf(orbit + angle, -PI, PI)
	_fit()

func _rotate_orbit_drag(pixels: float) -> void:
	_rotate_orbit(-pixels / maxf(1.0, get_viewport().get_visible_rect().size.x) * CAMERA_DRAG_RAD_PER_WIDTH * orbit_speed_scale)

func _personal_rubble_selection()->bool:
	return last_sim!=null and last_sim.resource_priority.get("personal_rubble_order",false) and allow_vehicle_pick and selected_miner>=0 and selected_miner<last_sim.workers.size() and last_sim.workers[selected_miner].vehicle=="" and last_sim.workers[selected_miner].state!="evacuated" and selected_vehicle<0 and selected_parked_vehicle==Vector2i(-1,-1) and selected_structure==Vector2i(-1,-1) and crew_box_indices.is_empty() and view_mode=="top" and not last_sim.finished and not last_sim.failed

func _personal_rubble_gesture_available()->bool:
	return _personal_rubble_selection() and not animation_paused and not orbit_input_blocked

func _cancel_right_gesture() -> void:
	_pickup_gesture = false
	_rubble_gesture_miner = -1
	_right_held = false
	_right_pan_started = false

func _issue_specimen_pick(c:Vector2i,point:Vector2)->bool:
	if not allow_vehicle_pick or not crew_box_indices.is_empty() or selected_miner<0 or animation_paused or view_mode!="top" or not specimen_picker.is_valid() or _is_crew_pointer_blocked(point):return false
	if last_sim==null or not "resource_priority" in last_sim or not last_sim.resource_priority.has("specimen_pickup") or not last_sim.piles.has(c) or not _revealed(last_sim,c):return false
	var kind:String=specimen_picker.call(c,cam,point)
	if kind.is_empty():return false
	specimen_command.emit(c,kind);return true

func _activate_primary_pointer(shift: bool, keep_clear_for_crew := false) -> bool:
	var c := _pick(last_mouse)
	if truck_load_aim:
		if not animation_paused and view_mode=="top":truck_target_pressed.emit(c)
		return true
	if (shift and allow_drill_helper_pick and allow_vehicle_pick and last_sim != null
			and last_sim.queued.has(c) and kinds.get(c, "") in ["wall", "dirt"]):
		drill_helper_pressed.emit(c)
		return true
	var driver := _pick_vehicle(last_mouse,_pick_distance_sq,c)
	var person := _pick_miner(last_mouse,_pick_distance_sq)
	var vacant := _pick_parked_vehicle(last_mouse,_pick_distance_sq,c)
	var stranded_carrier := _pick_unclaimed_carrier(last_mouse,_pick_distance_sq)
	if not shift and driver<0 and person<0 and not parked.has(vacant) and not kinds.has(stranded_carrier) and _issue_specimen_pick(c,last_mouse):return true
	var has_terrain_action: bool = last_sim != null and kinds.has(c) and _revealed(last_sim,c) and (last_sim.structures.has(c) or last_sim.roads.has(c) or last_sim.construction_sites.has(c)
		or kinds.get(c,"") in ["dirt","wall","hard_rock","crystal","ore","rubble"]
		or c == last_sim.get_training_rider_dock() or last_sim.recharge_cells.has(c))
	if keep_clear_for_crew and driver < 0 and not parked.has(vacant) and person < 0 and not kinds.has(stranded_carrier) and not has_terrain_action:
		return false
	clear_crew_box()
	if driver >= 0:
		vehicle_pressed.emit(driver)
	elif parked.has(vacant):
		parked_vehicle_pressed.emit(vacant)
	elif person >= 0:
		miner_pressed.emit(person)
	elif kinds.has(stranded_carrier):
		tile_pressed.emit(stranded_carrier)
	elif kinds.has(c):
		tile_pressed.emit(c)
	return true

func clear_crew_box() -> void:
	if not crew_box_indices.is_empty():
		crew_box_indices.clear()
		for frame in _crew_box_frames.values(): frame.queue_free()
		_crew_box_frames.clear()
	_cancel_crew_drag()

func _cancel_crew_drag() -> void:
	if _crew_box_pending:
		_crew_box_pending = false
		_crew_box_overlay.queue_redraw()

func _draw_crew_box() -> void:
	if not crew_box_enabled or not visible or view_mode != "top":
		return
	var tint := Color("#89ebc8")
	if _crew_box_pending and _crew_box_start.distance_to(_crew_box_end) >= 8.0:
		var bounds := Rect2(_crew_box_start,_crew_box_end - _crew_box_start).abs()
		_crew_box_overlay.draw_rect(bounds,Color(0.54,0.92,0.78,0.12))
		_crew_box_overlay.draw_rect(bounds,tint,false,1.5)

func _finish_crew_box() -> void:
	var box := Rect2(_crew_box_start,_crew_box_end - _crew_box_start).abs()
	clear_crew_box()
	if last_sim == null:
		return
	for i in mini(miners.size(),last_sim.workers.size()):
		var worker: Dictionary = last_sim.workers[i]
		var miner := miners[i]
		if not miner.is_visible_in_tree() or not worker.vehicle.is_empty() or not _revealed(last_sim,worker.cell) or cam.is_position_behind(miner.global_position):
			continue
		var candidate := false
		for h in [0.42,0.6,0.23]:
			var p := cam.unproject_position(miner.global_position + Vector3.UP*h)
			if not box.has_point(p) or _is_crew_pointer_blocked(p):
				continue
			_pick(p)
			if _pick_miner(p,_pick_distance_sq,i) == i:
				candidate = true
				break
		if candidate:
			crew_box_indices.append(i)
	if crew_box_indices.size() == 1:
		var index: int = crew_box_indices[0]
		crew_box_indices.clear()
		set_meta("single_box_selection",true)
		miner_pressed.emit(index)
		remove_meta("single_box_selection")
	else:
		crew_box_selected.emit(crew_box_indices.size())
	_crew_box_overlay.queue_redraw()

func _is_crew_pointer_blocked(point: Vector2) -> bool:
	return crew_pointer_blocked.is_valid() and crew_pointer_blocked.call(point)

func _cancel_unhandled_crew_release(drag_id: int) -> void:
	if drag_id == _crew_box_drag_id:
		_cancel_crew_drag()

# Native touch is independent from mouse input. Android still emulates mouse
# for Controls; the world consumes only the native contact stream.
var touch_enabled := OS.has_feature("android") or "--touch-test" in OS.get_cmdline_user_args()
var touch_mode := "tap"
var _touch_points: Dictionary = {}
var _touch_start := Vector2.ZERO
var _touch_last := Vector2.ZERO
var _touch_started := 0
var _touch_moved := false
var _touch_multiple := false
var _touch_rejected := false
var touch_modal := false
var touch_safe_rect:=Rect2()
const TOUCH_PAIR_MIN_SPAN:=18.0
const TOUCH_TWIST_DEADZONE:=PI/120.0 # 1.5 degrees, with continuous hysteresis.
var _touch_pair_mid:=Vector2.ZERO
var _touch_pair_vector:=Vector2.ZERO
var _touch_twist_reference:=0.0
var _touch_pair_pending:=false
var _touch_pair_generation:=0


func _touch_pointer_blocked(point:Vector2)->bool:
	return (touch_safe_rect.has_area() and not touch_safe_rect.has_point(point)) or _is_crew_pointer_blocked(point)


func _touch_pair_positions()->PackedVector2Array:
	var ids:Array=_touch_points.keys()
	ids.sort()
	return PackedVector2Array([_touch_points[ids[0]],_touch_points[ids[1]]]) if ids.size()==2 else PackedVector2Array()

func _rebase_touch_pair()->void:
	_touch_pair_generation+=1
	_touch_pair_pending=false
	var points:=_touch_pair_positions()
	if points.size()!=2:
		_touch_pair_vector=Vector2.ZERO
		return
	_touch_pair_mid=(points[0]+points[1])*.5
	_touch_pair_vector=points[1]-points[0]
	_touch_twist_reference=_touch_pair_vector.angle()

func _touch_ground(point:Vector2)->Vector3:
	var origin:=cam.project_ray_origin(point)
	var ray:=cam.project_ray_normal(point)
	if absf(ray.y)<.0001:return Vector3.INF
	var distance:=-origin.y/ray.y
	return origin+ray*distance if distance>=0.0 else Vector3.INF

func _apply_touch_camera_transform(old_mid:Vector2,new_mid:Vector2,pinch:float,twist:float)->void:
	var anchor:=_touch_ground(old_mid)
	if not anchor.is_finite():return
	var old_focus:=center+pan
	var old_orbit:=orbit
	var old_zoom:=zoom
	if not is_zero_approx(twist):
		orbit=wrapf(orbit+twist,-PI,PI)
		# Normal desktop orbit deliberately fits the footprint at a new angle.
		# A touch twist instead keeps the apparent scale unless also pinching.
		var size:=get_viewport().get_visible_rect().size
		pinch*=_top_fit_distance(orbit,size)/maxf(.001,_top_fit_distance(old_orbit,size))
	zoom=clampf(zoom*pinch,.45 if keep_shore_work_scale else .7,3.0)
	var optics_changed:=not is_equal_approx(orbit,old_orbit) or not is_equal_approx(zoom,old_zoom)
	if optics_changed:
		_fit(false)
	var now:=_touch_ground(new_mid)
	if now.is_finite():
		var focus:=center+pan+anchor-now
		focus.x=clampf(focus.x,-.5,size_cells.x-.5)
		focus.y=old_focus.y
		focus.z=clampf(focus.z,-.5,size_cells.y-.5)
		pan=focus-center
	var moved:=not (center+pan).is_equal_approx(old_focus)
	if moved or optics_changed:
		_auto_frame=false
		_manual_pan_chosen=true
		_orbit_chosen=_orbit_chosen or not is_equal_approx(orbit,old_orbit)
		_scroll_zoom_chosen=_scroll_zoom_chosen or not is_equal_approx(zoom,old_zoom)
		camera_navigation_serial+=1
		_fit()

func _flush_touch_pair(generation:int)->void:
	if generation!=_touch_pair_generation or not _touch_pair_pending:return
	_touch_pair_pending=false
	if not _touch_world_active() or _touch_rejected or _touch_points.size()!=2:return
	var points:=_touch_pair_positions()
	if _touch_pointer_blocked(points[0]) or _touch_pointer_blocked(points[1]):
		_touch_rejected=true
		return
	var mid:Vector2=(points[0]+points[1])*.5
	var vector:Vector2=points[1]-points[0]
	var old_span:=_touch_pair_vector.length()
	var span:=vector.length()
	var factor:=1.0
	var twist:=0.0
	var segment:=vector-_touch_pair_vector
	var closest:=_touch_pair_vector
	if segment.length_squared()>.0001:
		var t:=clampf(-_touch_pair_vector.dot(segment)/segment.length_squared(),0.0,1.0)
		closest+=segment*t
	if old_span>=TOUCH_PAIR_MIN_SPAN and span>=TOUCH_PAIR_MIN_SPAN and closest.length()>=TOUCH_PAIR_MIN_SPAN:
		factor=span/old_span
		# Difference on the circle, not raw subtraction across +PI/-PI.
		var change:=angle_difference(_touch_twist_reference,vector.angle())
		if absf(change)>TOUCH_TWIST_DEADZONE:
			twist=signf(change)*(absf(change)-TOUCH_TWIST_DEADZONE)
			_touch_twist_reference=wrapf(_touch_twist_reference+twist,-PI,PI)
	else:
		# Coincident/crossing fingers have no stable bearing or scale.
		# Rebase without an angular/zoom jump as they separate again.
		_touch_twist_reference=vector.angle()
	_apply_touch_camera_transform(_touch_pair_mid,mid,factor,twist)
	_touch_pair_mid=mid
	_touch_pair_vector=vector

func cancel_touch() -> void:
	if touch_mode=="group":_cancel_crew_drag()
	_touch_points.clear()
	_rebase_touch_pair()
	_touch_moved = false
	_touch_multiple = false
	_touch_rejected = false

func _touch_world_active() -> bool:
	return visible and not orbit_input_blocked and not touch_modal and view_mode == "top" and last_sim != null and not last_sim.finished and not last_sim.failed

func _touch_event(event: InputEvent) -> void:
	if not _touch_world_active():
		cancel_touch()
		return
	if event is InputEventScreenTouch:
		var point: Vector2 = event.position
		if event.pressed:
			if _touch_points.is_empty():
				_touch_start = point
				_touch_last = point
				_touch_started = Time.get_ticks_msec()
				_touch_moved = false
				_touch_multiple = false
				_touch_rejected = _touch_pointer_blocked(point)
				if touch_mode=="group" and not _touch_rejected and crew_box_enabled and allow_vehicle_pick and not animation_paused:
					_crew_box_pending=true
					_crew_box_start=point
					_crew_box_end=point
			else:
				if touch_mode=="group":_cancel_crew_drag()
				_touch_multiple = true
				_touch_rejected = _touch_rejected or _touch_pointer_blocked(point)
				_flush_touch_pair(_touch_pair_generation)
			_touch_points[event.index] = point
			_rebase_touch_pair()
			return
		if not _touch_points.has(event.index):return
		if event.canceled or _touch_pointer_blocked(point):_touch_rejected=true
		else:_flush_touch_pair(_touch_pair_generation)
		_touch_points.erase(event.index)
		_rebase_touch_pair()
		if touch_mode=="group" and _crew_box_pending:
			if not event.canceled and not _touch_rejected and not _touch_multiple and _touch_moved and not animation_paused and not _touch_pointer_blocked(point):
				_crew_box_end=point
				_finish_crew_box()
			else:_cancel_crew_drag()
			touch_mode="tap"
		elif not event.canceled and not _touch_rejected and not _touch_multiple and not _touch_moved and point.distance_to(_touch_start)<12.0 and not _touch_pointer_blocked(point):
			var mode := touch_mode
			if mode == "tap" and Time.get_ticks_msec()-_touch_started>=480:mode="move"
			_touch_dispatch(point,mode)
			touch_mode = "tap"
		if _touch_points.is_empty():cancel_touch()
	elif event is InputEventScreenDrag and _touch_points.has(event.index):
		var point: Vector2 = event.position
		_touch_points[event.index] = point
		if _touch_rejected:return
		# Crossing a UI/safe-area boundary cancels the entire world contact,
		# including a single-finger pan or selection rectangle. Returning to
		# the field cannot revive the gesture until every finger lifts.
		if _touch_pointer_blocked(point):
			_touch_rejected=true
			if touch_mode=="group":
				_cancel_crew_drag()
				touch_mode="tap"
			return
		if _touch_points.size() == 2:
			# Godot can emit one drag per finger for the same physical move.
			# Coalesce them before measuring the pair so translating both
			# fingers never introduces a transient false twist/pinch.
			if not _touch_pair_pending:
				_touch_pair_pending=true
				_flush_touch_pair.call_deferred(_touch_pair_generation)
			return
		if _touch_multiple:return
		if not _touch_moved and point.distance_to(_touch_start)>=12.0:
			_touch_moved = true
		if _touch_moved:
			if touch_mode=="group":
				if _crew_box_pending:
					_crew_box_end=point
					_crew_box_overlay.queue_redraw()
				return
			_pan_pixels(-(point-_touch_last))
			_touch_last=point

func _touch_dispatch(point: Vector2, mode: String) -> void:
	if not _touch_world_active() or _touch_pointer_blocked(point):return
	last_mouse=point
	if mode in ["tap","assist"]:
		_activate_primary_pointer(mode=="assist")
		return
	var destination:=_pick(point)
	if not kinds.has(destination) or animation_paused:return
	if mode=="pickup" and selected_miner>=0:
		if not _issue_specimen_pick(destination,point):pile_command.emit(destination)
	elif mode=="rubble" and _personal_rubble_selection() and _personal_rubble_gesture_available():
		rubble_command.emit(destination)
	elif mode=="move" and (selected_miner>=0 or _command_vehicle_selected() or not crew_box_indices.is_empty()):
		ground_command.emit(destination)

func _input(event) -> void:
	if touch_enabled:
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			_touch_event(event)
			return
		if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventMouseMotion and visible:
		_edge_pointer_seen=true
		last_mouse=event.position
		if _is_crew_pointer_blocked(event.position):_hide_field_tip()
		elif mobile_mining_index>=0 and last_sim!=null and not animation_paused and not orbit_input_blocked and view_mode=="top" and mobile_mining_index<last_sim.workers.size():
			var w:Dictionary=last_sim.workers[mobile_mining_index]
			var cell:Vector2i=_pick(event.position)
			if w.state=="idle" and kinds.has(cell) and _revealed(last_sim,cell) and last_sim.mobile_mining_in_range(w.cell,cell):aim_mobile_emitter(mobile_mining_index,cell)
	# GUI release consumes the event before it reaches _unhandled_input.
	# Let a world release resolve first, otherwise discard the pending drag.
	if _crew_box_pending and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_cancel_unhandled_crew_release.call_deferred(_crew_box_drag_id)

func _unhandled_input(event):
	if touch_enabled and event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:return
	if not visible or orbit_input_blocked or view_mode != "top": return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# The PC vehicle interaction: a second click on the selected laser
		# carrier enters aim; clicking the physical carrier in aim exits.
		# Keep the normal mining toolbar as a parallel accessible control.
		if event.pressed and not animation_paused and not event.shift_pressed and not _is_crew_pointer_blocked(event.position) and (mobile_mining_index>=0 or (allow_vehicle_pick and event.double_click and selected_vehicle>=0)):
			var target:=_pick(event.position)
			var hit:=_pick_vehicle(event.position,_pick_distance_sq,target,mobile_mining_index>=0)
			var active_index:=mobile_mining_index if mobile_mining_index>=0 else selected_vehicle
			# During aim a wall target has precedence over the vehicle's broad
			# pick box. A close rock should never silently exit aim halfway
			# through repeated mining just because the turret is foregrounded.
			var wall_target:bool=mobile_mining_index>=0 and last_sim!=null and last_sim.cells.get(target,"") in ["dirt","wall","hard_rock"]
			if not wall_target and hit==active_index and last_sim!=null and hit>=0 and hit<last_sim.workers.size() and last_sim.workers[hit].vehicle in ["chrome_crusher","small_laser_cutter","large_laser_cutter"]:
				mobile_mining_toggled.emit(hit)
				return
		if not event.pressed and _crew_box_pending:
			if not crew_box_enabled or not allow_vehicle_pick or animation_paused or event.shift_pressed or _is_crew_pointer_blocked(event.position):
				_cancel_crew_drag()
				return
			_crew_box_end = event.position
			if _crew_box_moved or _crew_box_start.distance_to(_crew_box_end) >= 8.0:
				_finish_crew_box()
			else:
				last_mouse = _crew_box_start
				_activate_primary_pointer(false)
			return
		if event.pressed and crew_box_enabled and allow_vehicle_pick and _is_crew_pointer_blocked(event.position):
			_cancel_crew_drag()
			return
		if event.pressed and crew_box_enabled and allow_vehicle_pick and not animation_paused and not event.shift_pressed:
			last_mouse = event.position
			# Keep the existing press path for hard targets. Only an empty
			# start can become a drag, so a held wall/rig click never counts twice.
			if not _activate_primary_pointer(false,true):
				_crew_box_drag_id += 1
				_crew_box_pending = true
				_crew_box_moved = false
				_crew_box_start = event.position
				_crew_box_end = event.position
			return
	if _crew_box_pending and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_crew_box_end = event.position
		_crew_box_moved = _crew_box_moved or _crew_box_start.distance_to(_crew_box_end) >= 8.0
		_crew_box_overlay.queue_redraw()
		return
	if event is InputEventMouseMotion:
		last_mouse = event.position
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			if not _right_held:
				return
			if _right_pan_started:
				_rotate_orbit_drag(event.relative.x)
			else:
				var drag: Vector2 = last_mouse - _right_start
				if drag.length_squared() >= 25.0:
					_right_pan_started = true
					_rotate_orbit_drag(drag.x)
		elif event.shift_pressed and (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE):
			_rotate_orbit_drag(event.relative.x)
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_pan_pixels(-event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if not crew_box_indices.is_empty() and _is_crew_pointer_blocked(event.position):
			_cancel_right_gesture()
			return
		if event.pressed:
			_right_start = event.position
			_pickup_gesture = event.shift_pressed and selected_miner >= 0
			# Shift retains the existing resource pickup shortcut. Ctrl is
			# a separate personal order only for a single eligible selection;
			# hold that exact index over the same click/drag gesture.
			_rubble_gesture_miner = selected_miner if event.ctrl_pressed and not event.shift_pressed and _personal_rubble_selection() else -1
			if _rubble_gesture_miner>=0 and _is_crew_pointer_blocked(event.position):
				_cancel_right_gesture()
				return
			if event.shift_pressed and not crew_box_indices.is_empty():
				return
			_right_held = true
			_right_pan_started = false
		else:
			if _right_held and not _right_pan_started and event.position.distance_to(_right_start) < 5.0 and (selected_miner >= 0 or _command_vehicle_selected() or not crew_box_indices.is_empty()):
				var destination := _pick(event.position)
				if kinds.has(destination):
					if _pickup_gesture and selected_miner >= 0:
						if not _issue_specimen_pick(destination,event.position):pile_command.emit(destination)
					elif _rubble_gesture_miner>=0:
						if _rubble_gesture_miner==selected_miner and _personal_rubble_gesture_available() and not _is_crew_pointer_blocked(event.position):
							rubble_command.emit(destination)
					else:
						ground_command.emit(destination)
			_cancel_right_gesture()
	elif event is InputEventMouseButton and event.pressed:
		last_mouse = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			clear_crew_box()
			_activate_primary_pointer(event.shift_pressed)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_scale(1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.12)
		elif event.button_index == MOUSE_BUTTON_MIDDLE and event.double_click and last_sim != null:
			_frame_board(last_sim)
	elif event is InputEventMagnifyGesture:
		_zoom_scale(event.factor)
	elif event is InputEventPanGesture:
		_pan_pixels(event.delta*24.0)
	elif event is InputEventKey and event.pressed:
		match event.physical_keycode:
			KEY_Q, KEY_E:
				if not event.echo:
					_rotate_orbit(CAMERA_KEY_TAP * orbit_speed_scale if event.physical_keycode == KEY_Q else -CAMERA_KEY_TAP * orbit_speed_scale)
			KEY_LEFT: _pan_pixels(Vector2(-35,0))
			KEY_RIGHT: _pan_pixels(Vector2(35,0))
			KEY_UP: _pan_pixels(Vector2(0,-35))
			KEY_DOWN: _pan_pixels(Vector2(0,35))

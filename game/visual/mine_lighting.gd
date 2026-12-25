extends Node3D
## Stage lighting for the mining cavern; kept separate from tile picking and jobs.

const DrillContact := preload("res://game/visual/miner_drill_fx.gd")
const WORK_ROCK := ["dirt","wall","hard","hard_rock","crystal","ore","solid","solid_rock"]

var _env := Environment.new()
var _key := DirectionalLight3D.new()
var _spill: Array[OmniLight3D] = []
var _signatures: Array = []
var _quality := "medium"
var _max_spill := 8
var _max_lava := 3
var _local_pools := false
var _cave_light_scale:=1.0
var _max_impact := 2
var _max_personal := 2

# Only terrain-derived candidates are cached. Structure power may change
# independently of a tile revision, so remains authoritative each frame.
var _terrain_sim := 0
var _terrain_revision := -1
var _terrain_fog := false
var _lava_candidates: Array = []
var _crystal_candidates: Array = []

func setup(camera: Camera3D) -> void:
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color("#181c1d") if compatibility else Color("#151d22")
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("#a5bac1")
	_env.ambient_light_energy = 0.39
	_env.fog_enabled = true
	# Compatibility's blue haze flattens the surrounding rock at overview.
	# Let its existing grain read a little farther away without lighting it up.
	_env.fog_light_color = Color("#25292b") if compatibility else Color("#23343d")
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 9.0
	_env.fog_depth_end = 54.0 if compatibility else 52.0
	_env.fog_depth_curve = 1.65
	_env.fog_density = 0.78
	_env.fog_sky_affect = 0.0
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	camera.environment = _env
	add_child(_key)
	_key.rotation_degrees = Vector3(-49.0, -40.0, 0)
	_key.light_color = Color("#e5e6d7")
	_key.light_energy = 0.78
	_key.shadow_enabled = true
	_key.directional_shadow_max_distance = 36.0
	# The shallow mine camera exposed self-shadow bands on the large floor and
	# road faces. Keep the key's real shadows but allow enough depth separation.
	_key.shadow_bias = 0.42 if compatibility else 0.14
	_key.shadow_normal_bias = 1.12
	for i in 12:
		var lamp := OmniLight3D.new()
		lamp.visible = false
		lamp.omni_attenuation = 0.85
		lamp.light_specular = 0.35
		add_child(lamp)
		_spill.append(lamp)
	# Darker cavern fill with local work and equipment lights. Keep a
	# reversible capture switch for side-by-side renderer comparisons.
	set_local_pools(OS.get_environment("RR_LOCAL_CAVERN_LIGHTING") != "0")
	set_quality(_quality)

func set_local_pools(on: bool) -> void:
	_local_pools = on
	_env.ambient_light_color = Color("#99afba") if on else Color("#a5bac1")
	_apply_cave_fill()
	_terrain_revision = -1
	_signatures = [null]

# Authored local pools, damage, resource and operation lamps remain unchanged.
# Compatibility and Forward+ use the same scene-light controls; no extra
# screen pass or adjustment shader and no change to concealed terrain.
func set_cave_light(percent:int)->void:
	_cave_light_scale=clampf(float(percent)/100.,.70,1.30)
	_apply_cave_fill()

func _apply_cave_fill()->void:
	_env.ambient_light_energy=(.275 if _local_pools else .39)*_cave_light_scale
	_key.light_energy=(.52 if _local_pools else .78)*_cave_light_scale

func set_quality(quality: String) -> void:
	var preset := quality if quality in ["low","medium","high"] else "medium"
	if preset != _quality:
		_terrain_revision = -1
	_quality = preset
	match _quality:
		"low":
			_key.shadow_enabled = false
			_max_spill = 3
			_max_lava = 2
			_max_impact = 1
			_max_personal = 1
		"medium":
			_key.shadow_enabled = true
			_key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_key.directional_shadow_max_distance = 31.0
			_key.directional_shadow_fade_start = 0.76
			_max_spill = 8
			_max_lava = 3
			_max_impact = 2
			_max_personal = 2
		"high":
			_key.shadow_enabled = true
			_key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			_key.directional_shadow_max_distance = 43.0
			_key.directional_shadow_fade_start = 0.79
			_max_spill = 12
			_max_lava = 5
			_max_impact = 3
			_max_personal = 3
	# Screen-space contact shading and subtle emissive halos are opt-in High effects.
	# Avoid renderer-dependent effects on the Compatibility fallback.
	var modern_high := _quality == "high" and RenderingServer.get_current_rendering_method() == "forward_plus"
	_env.ssao_enabled = modern_high
	_env.ssao_radius = 0.60
	_env.ssao_intensity = 0.92
	_env.ssao_detail = 0.42
	_env.ssao_sharpness = 0.84
	_env.glow_enabled = modern_high
	_env.glow_intensity = 0.35
	_env.glow_hdr_threshold = 1.10
	_env.glow_hdr_scale = 1.15
	_env.glow_bloom = 0.0
	# Reset the lamp signature to force any visible lights removed by a preset to turn off.
	_signatures = [null]
	for i in range(_max_spill,_spill.size()):
		_spill[i].hide()

func _scan_terrain(sim, fog: bool) -> void:
	_lava_candidates.clear()
	_crystal_candidates.clear()
	var last_lava := Vector2i(-200, -200)
	var max_crystals := mini(7,_max_spill)
	# Source order and spacing are preserved. Selecting crystals now and
	# applying the available budget later is equivalent to the old two scans.
	for cell in sim.cells:
		if _lava_candidates.size() >= _max_lava and _crystal_candidates.size() >= max_crystals:
			break
		var kind: String = sim.cells[cell]
		if kind != "lava" and kind != "crystal":
			continue
		if fog and not sim.revealed.has(cell):
			continue
		if kind == "lava" and _lava_candidates.size() < _max_lava:
			if (cell-last_lava).length() < 2.4:
				continue
			last_lava = cell
			_lava_candidates.append([Vector3(cell.x,0.54,cell.y),Color("#ff7421"),1.53,3.7])
		elif kind == "crystal" and _crystal_candidates.size() < max_crystals:
			_crystal_candidates.append([Vector3(cell.x,1.0,cell.y),Color("#96ff53"),0.40,2.1])

func render(sim, terrain_revision: int = -1) -> void:
	if int(sim.width) < 1:
		_terrain_revision = -1
		_apply_lamps([])
		return
	var current_id: int = sim.get_instance_id()
	var fog: bool = sim.fog_enabled
	if terrain_revision < 0 or current_id != _terrain_sim or fog != _terrain_fog or terrain_revision != _terrain_revision:
		_scan_terrain(sim,fog)
		_terrain_sim = current_id
		_terrain_revision = terrain_revision
		_terrain_fog = fog
	var lamps: Array = _work_lamps(sim,fog) if _local_pools else []
	var lava_budget := _max_spill
	if _local_pools and _quality == "low":
		for cell in sim.structures:
			if sim.structures[cell].get("powered",false) and (not fog or sim.revealed.has(cell)):
				lava_budget -= 1
				break
	for candidate in _lava_candidates:
		if lamps.size() >= lava_budget: break
		lamps.append(candidate)
	for cell in sim.structures:
		if lamps.size() >= _max_spill:
			break
		if fog and not sim.revealed.has(cell):
			continue
		var b: Dictionary = sim.structures[cell]
		if not b.get("powered", false):
			continue
		var tint := Color("#e6bc75")
		var energy := 0.72
		match b.kind:
			"teleport_pad", "super_teleport", "docks":
				tint = Color("#63cade")
				energy = 0.92
			"energy_fence":
				tint = Color("#59d6ee")
				energy = 0.48
			"support_station":
				tint = Color("#78d6b8")
				energy = 0.62
		var pool_scale := 1.24 if _local_pools else 1.0
		lamps.append([Vector3(cell.x,0.82,cell.y),tint,energy*pool_scale,2.77 if _local_pools else 3.3])
	if _local_pools:
		_personal_lamps(sim,fog,lamps)
	if lamps.size() <= 5 and lamps.size() < _max_spill:
		for candidate in _crystal_candidates:
			if lamps.size() >= mini(7,_max_spill):
				break
			lamps.append(candidate)
	_apply_lamps(lamps)

func _work_lamps(sim,fog: bool) -> Array:
	var contacts: Array = []
	for worker in (sim.workers if "workers" in sim else []):
		if contacts.size() >= _max_impact: break
		if worker.state != "digging" or not worker.path.is_empty(): continue
		var cell: Vector2i = worker.cell
		var target: Vector2i = worker.target
		if not sim.cells.get(target,"") in WORK_ROCK: continue
		if fog and (not sim.revealed.has(target) or not sim.revealed.has(cell)): continue
		var pos: Vector2 = worker.pos
		var at := Vector2(target)
		var outward := (pos-at).normalized()
		if outward == Vector2.ZERO: continue
		# Match the hand drill's five contact strokes; vehicle bores get a
		# slightly deeper lamp, never a full screen flash.
		var cycle: float = sim.hand_drill_stroke(worker) if sim.has_method("hand_drill_stroke") else float(worker.progress)
		var pulse := DrillContact.strike_force(cycle)
		var mounted: bool = not worker.vehicle.is_empty()
		var p := at+outward*(.62 if mounted else .69)
		var heat := .48 + (1.12 if mounted else 1.65)*pulse
		contacts.append([Vector3(p.x,.49 if mounted else .47,p.y),Color("#fffaf3"),heat,1.19])
	return contacts

func _personal_lamps(sim,fog: bool,lamps: Array) -> void:
	var filled: Array[Vector2] = []
	for worker in (sim.workers if "workers" in sim else []):
		if filled.size() >= _max_personal or lamps.size() >= _max_spill: break
		if worker.state in ["evacuated","carrier_stowed"]: continue
		var cell: Vector2i = worker.cell
		var pos: Vector2 = worker.pos
		if fog and not sim.revealed.has(cell): continue
		if filled.any(func(prior): return pos.distance_squared_to(prior) < 1.21): continue
		if worker.state == "digging" and worker.path.is_empty(): continue
		var aim := Vector2.ZERO
		if not worker.path.is_empty(): aim = pos.direction_to(Vector2(worker.path.front()))
		var p := pos + aim*.37
		lamps.append([Vector3(p.x,.58,p.y),Color("#ffdfae"),.33,1.55])
		filled.append(pos)

func _apply_lamps(lamps: Array) -> void:
	if lamps == _signatures:
		return
	_signatures = lamps
	for i in _spill.size():
		var lamp := _spill[i]
		lamp.visible = i < lamps.size()
		if lamp.visible:
			var p: Array = lamps[i]
			lamp.position = p[0]
			lamp.light_color = p[1]
			lamp.light_energy = p[2]
			lamp.omni_range = p[3]

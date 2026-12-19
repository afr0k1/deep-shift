extends RefCounted
## Compact rock-face impacts for the handheld drill. Entirely visual; every
## new burst consumes a distinct progress step from the active mining job.

const POWDER := preload("res://game/visual/collapse_dust.gdshader")
const STRIKES := 5.0
const MAX_MINERS := 10
const BANKS := 2
const PUFFS := 3
const CHIPS := 6
const SPAN := .39

var _quad := QuadMesh.new()
var _chip := SphereMesh.new()
var _stone: Array[StandardMaterial3D] = []
var _ice: Array[StandardMaterial3D] = []
var _active: Dictionary = {}

func _init() -> void:
	_chip.radial_segments = 5
	_chip.rings = 2
	for color in [Color("918880"),Color("b1a59a"),Color("777f7e")]:
		var surface := StandardMaterial3D.new()
		surface.albedo_color = color
		surface.roughness = .83
		_stone.append(surface)
	for color in [Color("8ab9d1"),Color("c3dce6"),Color("708ea6")]:
		var surface := StandardMaterial3D.new()
		surface.albedo_color = color
		surface.roughness = .49
		_ice.append(surface)

static func strike_force(progress: float) -> float:
	var p := fposmod(progress*STRIKES,1.0)
	return pow(maxf(0.0,cos(p*TAU)),7.0)

func clear() -> void:
	for id in _active.keys(): stop(id)

func stop(id: int) -> void:
	if not _active.has(id): return
	var burst: Node3D = _active[id].node
	if is_instance_valid(burst):
		burst.hide()
		burst.queue_free()
	_active.erase(id)

func retain(doing: Dictionary) -> void:
	for id in _active.keys():
		if not doing.has(id): stop(id)

func sync(parent: Node3D, id: int, cell: Vector2i, rock: String,
		impact: Vector3, outward: Vector3, progress: float, dt: float, camera_basis: Basis, frozen_face := false) -> void:
	if not _active.has(id) and _active.size() >= MAX_MINERS: return
	if _active.has(id) and (_active[id].cell != cell or progress < float(_active[id].progress)-.023):
		stop(id)
	if not _active.has(id):
		_active[id] = _pool(parent,id,cell)
	var fx: Dictionary = _active[id]
	var slot := int(floor(progress*STRIKES))
	if slot > fx.slot:
		fx.slot = slot
		_spray(fx,impact,outward,rock,frozen_face)
	fx.progress = progress
	_update(fx,dt,camera_basis)

func _pool(parent: Node3D,id: int,cell: Vector2i) -> Dictionary:
	var node := Node3D.new()
	node.name = "HandDrillContact%d" % id
	parent.add_child(node)
	var groups: Array[Dictionary] = []
	for k in BANKS:
		var dust: Array[MeshInstance3D] = []
		var fragments: Array[MeshInstance3D] = []
		for i in PUFFS:
			var cloud := MeshInstance3D.new()
			cloud.name = "Powder%d_%d" % [k,i]
			cloud.mesh = _quad
			var mat := ShaderMaterial.new()
			mat.shader = POWDER
			cloud.material_override = mat
			cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(cloud)
			cloud.hide()
			dust.append(cloud)
		for i in CHIPS:
			var shard := MeshInstance3D.new()
			shard.name = "Chip%d_%d" % [k,i]
			shard.mesh = _chip
			shard.material_override = _stone[i%_stone.size()]
			shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(shard)
			shard.hide()
			fragments.append(shard)
		groups.append({"dust":dust,"chips":fragments,"age":1.0})
	return {"node":node,"cell":cell,"progress":-1.0,"slot":-1,"groups":groups}

func _spray(fx: Dictionary, impact: Vector3, outward: Vector3, rock: String, frozen_face: bool) -> void:
	var pulse: Dictionary = fx.groups[fx.slot % BANKS]
	pulse.age = 0.0
	pulse.impact = impact
	pulse.outward = outward
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([fx.cell,fx.slot,impact])
	pulse.dust_paths = []
	pulse.chip_paths = []
	var sideways := outward.cross(Vector3.UP)
	for i in PUFFS:
		pulse.dust_paths.append({
			"bias":sideways*rng.randf_range(-.050,.050)+Vector3.UP*rng.randf_range(-.036,.045),
			"drift":outward*rng.randf_range(.13,.25)+sideways*rng.randf_range(-.25,.25)+Vector3.UP*rng.randf_range(.14,.37),
			"roll":rng.randf_range(-.7,.7),"size":rng.randf_range(.113,.156)})
	for i in CHIPS:
		pulse.chip_paths.append({
			"speed":outward*rng.randf_range(.33,.90)+sideways*rng.randf_range(-.49,.49)+Vector3.UP*rng.randf_range(.46,1.05),
			"angle":Vector3(rng.randf(),rng.randf(),rng.randf())*TAU,
			"spin":Vector3(rng.randf(),rng.randf(),rng.randf())*7.0,
			"size":rng.randf_range(.026,.054)})
	var shade := Vector3(.80,.80,.77) if rock == "hard_rock" else Vector3(.84,.80,.73)
	var palette := _ice if frozen_face else _stone
	if frozen_face:
		shade = Vector3(.68,.77,.84)
	for i in CHIPS:
		pulse.chips[i].material_override = palette[i % palette.size()]
	for cloud in pulse.dust:
		cloud.material_override.set_shader_parameter("tint",shade)

func _update(fx: Dictionary, dt: float, camera_basis: Basis) -> void:
	for pulse in fx.groups:
		var age: float = pulse.age
		if age >= SPAN:
			for mote in pulse.dust: mote.hide()
			for shard in pulse.chips: shard.hide()
			continue
		pulse.age = minf(age+dt,SPAN)
		var stage := age/SPAN
		for i in PUFFS:
			var node: MeshInstance3D = pulse.dust[i]
			var drift: Dictionary = pulse.dust_paths[i]
			var delay := float(i)*.031
			var now := age-delay
			if now < 0:
				node.hide()
				continue
			node.show()
			node.position = pulse.impact+drift.bias+drift.drift*now
			var width: float = drift.size*(.65+stage*1.03)
			node.basis = (camera_basis*Basis(Vector3.BACK,drift.roll+stage*.22)).scaled_local(Vector3(width,width*.83,1))
			var density := smoothstep(-.012,.045,now)*(1.0-smoothstep(.15,SPAN,age))*.68
			node.material_override.set_shader_parameter("density",density)
		for i in CHIPS:
			var shard: MeshInstance3D = pulse.chips[i]
			var flow: Dictionary = pulse.chip_paths[i]
			var p: Vector3 = pulse.impact+flow.speed*age+Vector3.DOWN*4.9*age*age
			if p.y < .030:
				shard.hide()
				continue
			shard.show()
			shard.position = p
			shard.rotation = flow.angle+flow.spin*age
			shard.scale = Vector3(1,.80,.72)*float(flow.size)*lerpf(1.0,.62,stage)

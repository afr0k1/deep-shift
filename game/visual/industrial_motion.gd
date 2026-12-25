extends RefCounted
## Local moving parts for fused authored industrial meshes. No per-frame mesh work.
const Geometry = preload("res://game/visual/industrial_art.gd")
const Y = Vector3.UP
const Z = Vector3.BACK
var _geo = Geometry.new()
var _cache: Dictionary = {}
var _vapor_map: ImageTexture
var _vapor_quad: QuadMesh


class Mechanism extends Node3D:
	var kind := ""
	var rotors: Array[Node3D] = []
	var powered := false
	var radians := 0.0
	var velocity := 0.0
	var working_speed := 0.0
	var vertical := true
	var vapor: Array[MeshInstance3D] = []
	var vapor_time := 0.0

	var last_clock:=0.0

	func pose(seconds:float)->void:
		# Original rates are per wall second at 1x; integrate the ramp
		# analytically on the game's .8x simulation time instead.
		var dt:=maxf(0.,seconds-last_clock)/.8
		last_clock=seconds
		if dt<=0. or not is_visible_in_tree():return
		if not vapor.is_empty() and powered:
			vapor_time=fposmod(vapor_time+dt,2.4)
			_apply_vapor()
		var goal:=working_speed if powered else 0.
		var acceleration:=9.4 if powered else 7.2
		var ramp:=minf(dt,absf(goal-velocity)/acceleration)
		var distance:=velocity*ramp+.5*signf(goal-velocity)*acceleration*ramp*ramp+goal*(dt-ramp)
		velocity=move_toward(velocity,goal,dt*acceleration)
		if distance>0.:
			radians=fposmod(radians+distance,TAU)
			_apply_phase()

	func checkpoint()->Dictionary:
		return {"kind":kind,"powered":powered,"radians":radians,"velocity":velocity,"vapor_time":vapor_time}

	func _apply_phase() -> void:
		for i in rotors.size():
			var phase := radians if i==0 else .44-radians
			if vertical:
				rotors[i].rotation.y = phase
			elif kind == "support_station":
				# Tilt a spinning intake to the actual new intake cheek instead
				# of leaving it floating at the old cylinder height.
				rotors[i].basis = (Basis(Vector3.RIGHT,-1.17)*Basis(Vector3.BACK,phase)).scaled_local(Vector3.ONE*.52)
			else:
				rotors[i].rotation.z = phase

	func _apply_vapor() -> void:
		for i in vapor.size():
			var puff := vapor[i]
			puff.visible = powered
			var age := fposmod(vapor_time/2.4+float(i)/vapor.size(),1.0)
			var spread := .055+.15*age
			puff.position = Vector3(sin(i*2.39+age*2.8)*spread,.95+age*.58,-.16+cos(i*2.39+age)*spread)
			puff.scale = Vector3.ONE*(.31+age*.29)
			var opacity := sin(PI*age)*.21
			var mat := puff.material_override as StandardMaterial3D
			mat.albedo_color = Color(.43,.88,.40,opacity)


func attach(model: Node3D, kind: String, powered: bool, cell: Vector2i, previous: Node3D = null, clock:=0.0, restored:Dictionary={}) -> Node3D:
	if kind not in ["power_station","support_station","tool_store"]:
		return null
	var existing := model.get_node_or_null("IndustrialMotion") as Mechanism
	if existing != null:
		existing.pose(clock)
		existing.powered = powered
		existing._apply_vapor()
		return existing
	if _geo.mats.is_empty(): _geo._materials()
	var rig := Mechanism.new()
	rig.name = "IndustrialMotion"
	rig.kind = kind
	rig.powered = powered
	rig.last_clock=clock
	rig.radians = TAU*float(posmod(cell.x*37+cell.y*73,97))/97.0
	if previous is Mechanism and previous.kind == kind:
		rig.radians = previous.radians
		rig.velocity = previous.velocity
		rig.vapor_time = previous.vapor_time
	elif restored.get("kind")==kind and restored.get("powered")==powered:
		rig.radians=restored.radians
		rig.velocity=restored.velocity
		rig.vapor_time=restored.vapor_time
	match kind:
		"power_station":
			rig.working_speed = 2.45
			_rotor(rig,"ExciterRotor",Vector3(0,1.228,0),_mesh("exciter"))
		"support_station":
			rig.working_speed = 7.7
			rig.vertical = false
			for i in 2:
				var side := -1.0 if i==0 else 1.0
				var suffix := "Left" if i==0 else "Right"
				var face := Vector3(side*.205,.298,.387)
				var casing := _part(rig,"VentHousing"+suffix,face,_mesh("vent_shroud"))
				casing.basis = Basis(Vector3.RIGHT,-1.17).scaled_local(Vector3.ONE*.52)
				_rotor(rig,"VentRotor"+suffix,face+Vector3(0,.014,.006),_mesh("vent_rotor"))
			_attach_vapor(rig)
		"tool_store":
			rig.working_speed = 4.6
			_part(rig,"FanHousing",Vector3(-.108,.818,-.054),_mesh("roof_shroud"))
			_rotor(rig,"RoofRotor",Vector3(-.108,.842,-.054),_mesh("roof_rotor"))
	model.add_child(rig)
	rig._apply_phase()
	rig._apply_vapor()
	return rig

func _attach_vapor(rig: Mechanism) -> void:
	if _vapor_map == null:
		var noise := FastNoiseLite.new()
		noise.seed = 1924
		noise.frequency = .085
		var img := Image.create(64,64,false,Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var uv := (Vector2(x,y)+Vector2(.5,.5))/32.0-Vector2.ONE
				var feather := maxf(0.0,1.0-uv.length_squared())
				var density := clampf(.70+noise.get_noise_2d(x,y)*.44,0.0,1.0)
				img.set_pixel(x,y,Color(1,1,1,feather*feather*density))
		_vapor_map = ImageTexture.create_from_image(img)
		_vapor_quad = QuadMesh.new()
		_vapor_quad.size = Vector2.ONE
	# A handful of soft translucent billboards. No geometry recreation, no
	# simulation effects, no particles emitted while the machine is unpowered.
	for i in 6:
		var puff := MeshInstance3D.new()
		puff.name = "AirVapor%d" % i
		puff.mesh = _vapor_quad
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = _vapor_map
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		puff.material_override = mat
		rig.add_child(puff)
		rig.vapor.append(puff)

func _part(parent: Node3D, label: String, offset: Vector3, mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.position = offset
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _rotor(rig: Mechanism, label: String, offset: Vector3, mesh: Mesh) -> void:
	rig.rotors.append(_part(rig,label,offset,mesh))

func _mesh(key: String) -> ArrayMesh:
	if _cache.has(key): return _cache[key]
	_geo.buckets.clear()
	match key:
		"exciter":
			# Visible asymmetric counterweights on an annular exciter collar.
			_geo._turn(1,Vector3.ZERO,[[-.023,.107],[-.016,.136],[.016,.136],[.025,.112],[.025,.087],[-.023,.087],[-.023,.107]],Y,32)
			for i in 6:
				var yaw := Basis(Y,i*TAU/6)
				_geo._h(3 if i%2==0 else 0,yaw*Z*.143+Y*.006,.070,.035,.047,.012,yaw)
				_geo._disc(4,yaw*Z*.147+Y*.027,.013,.012,Y,12)
			_geo._h(2,Vector3(.076,.031,-.108),.048,.020,.034,.010,Basis(Y,-.66))
		"vent_shroud":
			_geo._disc(2,-Z*.012,.086,.038,Z,24)
			_geo._disc(0,Z*.007,.071,.016,Z,24)
			_geo._turn(1,Vector3.ZERO,[[.008,.076],[.020,.076],[.026,.067],[.026,.059],[.008,.059]],Z,32)
			for i in 3:
				_geo._disc(4,Y.rotated(Z,i*TAU/3+.27)*.071+Z*.022,.006,.010,Z,8)
		"vent_rotor":
			_geo._disc(1,-Z*.004,.021,.015,Z,18)
			for i in 5:
				var spin := Basis(Z,i*TAU/5)
				_geo._h(4,spin*Vector3(.009,.034,0),.024,.046,.006,.008,spin*Basis(Z,.39))
			_geo._disc(2,Z*.004,.012,.008,Z,14)
		"roof_shroud":
			_geo._disc(0,-Y*.018,.101,.034,Y,24)
			_geo._turn(1,Vector3.ZERO,[[-.015,.107],[.008,.107],[.017,.096],[.016,.083],[-.010,.084]],Y,36)
			for i in 4:
				_geo._disc(4,Z.rotated(Y,(i+.5)*TAU/4)*.095+Y*.018,.008,.008,Y,10)
		"roof_rotor":
			for i in 6:
				var spin := Basis(Y,i*TAU/6)
				_geo._h(4,spin*Vector3(.006,0,.048),.027,.007,.055,.010,spin*Basis(Y,.33))
			_geo._disc(3,Vector3.ZERO,.026,.016,Y,18)
			_geo._disc(0,Y*.011,.012,.008,Y,12)
	var result := ArrayMesh.new()
	for st in _geo.buckets.values():
		st.index()
		st.commit(result)
	_cache[key] = result
	_geo.buckets.clear()
	return result

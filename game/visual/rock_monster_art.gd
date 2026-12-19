extends RefCounted
## Articulated shale, ice and magma creatures; no collision or gameplay rules here.

const STONE_SHADER := preload("res://game/visual/rock_monster_stone.gdshader")
const STRATA := preload("res://game/visual/cave_stone.png")

const ICE_SHADER := preload("res://game/visual/monster_ice.gdshader")
const LAVA_SHADER := preload("res://game/visual/monster_lava.gdshader")

var _prototype: Node3D
var _ice_prototype: Node3D
var _lava_prototype: Node3D
var _lava_material := ShaderMaterial.new()
var _ice_material := ShaderMaterial.new()
var _ice_eye := StandardMaterial3D.new()
var _ice_glint := StandardMaterial3D.new()
var _rock_material := ShaderMaterial.new()
var _eye_material := StandardMaterial3D.new()
var _glint_material := StandardMaterial3D.new()
var _red_visor := StandardMaterial3D.new()
var _ivory := StandardMaterial3D.new()
var _lava_eye := StandardMaterial3D.new()
var _rng := RandomNumberGenerator.new()
var _tool: SurfaceTool

func _init() -> void:
	_lava_material.shader = LAVA_SHADER
	_lava_material.set_shader_parameter("relief", STRATA)
	_ice_material.shader = ICE_SHADER
	_ice_material.set_shader_parameter("relief", STRATA)
	_ice_eye.albedo_color = Color("48d8ed")
	_ice_eye.emission_enabled = true
	_ice_eye.emission = Color("48deff")
	_ice_eye.emission_energy_multiplier = 1.8
	_ice_glint.albedo_color = Color("e6ffff")
	_ice_glint.emission_enabled = true
	_ice_glint.emission = Color("bbfdff")
	_ice_glint.emission_energy_multiplier = 2.0
	_rock_material.shader = STONE_SHADER
	_rock_material.set_shader_parameter("relief", STRATA)
	_red_visor.albedo_color = Color("de1f09")
	_red_visor.emission_enabled = true
	_red_visor.emission = Color("ef1706")
	_red_visor.emission_energy_multiplier = .92
	_red_visor.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ivory.albedo_color = Color("c2a87b")
	_ivory.roughness = .73
	_lava_eye.albedo_color = Color("ffdb58")
	_lava_eye.emission_enabled = true
	_lava_eye.emission = Color("fff074")
	_lava_eye.emission_energy_multiplier = 1.4
	_lava_eye.cull_mode = BaseMaterial3D.CULL_DISABLED
	_eye_material.albedo_color = Color("ff9c2a")
	_eye_material.emission_enabled = true
	_eye_material.emission = Color("ffa021")
	_eye_material.emission_energy_multiplier = 1.65
	_glint_material.albedo_color = Color("ffe9ab")
	_glint_material.emission_enabled = true
	_glint_material.emission = Color("ffd87c")
	_glint_material.emission_energy_multiplier = 1.90

func _part(parent: Node3D, label: String, p: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.name = label
	joint.position = p
	parent.add_child(joint)
	return joint

func _bake(parent: Node3D, ice := false, molten := false) -> void:
	var stone := MeshInstance3D.new()
	stone.mesh = _tool.commit()
	stone.material_override = _lava_material if molten else (_ice_material if ice else _rock_material)
	parent.add_child(stone)

func _begin() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func _facet(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	for pt in [a,b,c]:
		_tool.set_normal(n)
		_tool.set_color(col)
		_tool.add_vertex(pt)

func _shard(pos: Vector3, size: Vector3, color: Color, angles := Vector3.ZERO, sides := 9, rough := 0.18) -> void:
	var basis := Basis.from_euler(angles)
	var rings: Array[PackedVector3Array] = []
	var phi := _rng.randf_range(0, TAU)
	var xz_jitter := PackedFloat32Array()
	for i in sides:
		xz_jitter.append(_rng.randf_range(1.-rough, 1.+rough))
	for j in 4:
		var y := [-.85,-.37,.37,.87][j] as float
		var r := [.58,.94,1.0,.62][j] as float
		var ring := PackedVector3Array()
		for i in sides:
			var a := phi+float(i)*TAU/sides+_rng.randf_range(-.075,.075)
			var wave := r*xz_jitter[i]*_rng.randf_range(.94,1.06)
			var x := signf(cos(a))*pow(absf(cos(a)),.63)
			var z := signf(sin(a))*pow(absf(sin(a)),.63)
			var v := Vector3(x*wave,y+_rng.randf_range(-rough,rough),z*wave)
			ring.append(pos + basis * (v * size))
		rings.append(ring)
	for j in 3:
		for i in sides:
			var k := (i+1)%sides
			var shade := color.lerp(Color("79745e"), _rng.randf_range(0,.15)).darkened(_rng.randf_range(0,.13))
			_facet(rings[j][i],rings[j][k],rings[j+1][k],shade)
			_facet(rings[j][i],rings[j+1][k],rings[j+1][i],shade.lightened(.025))
	for i in sides:
		var k := (i+1)%sides
		_facet(pos+basis*(Vector3.UP*size.y),rings[3][i],rings[3][k],color.lightened(.06))
		_facet(pos-basis*(Vector3.UP*size.y),rings[0][k],rings[0][i],color.darkened(.22))

func _eye(parent: Node3D, side: int, pupil: bool, ice := false) -> void:
	var a := Vector3(.039*side,.019,-.181)
	var b := Vector3(.093*side,.037,-.170)
	var c := Vector3(.096*side,.013,-.177)
	var d := Vector3(.041*side,-.004,-.190)
	if pupil:
		a = a.lerp(b, .35).lerp(d,.31) + Vector3.FORWARD*.006
		b = a + Vector3(.020*side,.007,.002)
		c = b + Vector3(0,-.011,-.004)
		d = a + Vector3(0,-.012,-.003)
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	if ice:
		t.set_material(_ice_glint if pupil else _ice_eye)
	else:
		t.set_material(_glint_material if pupil else _eye_material)
	for pt in ([a,c,b,c,a,d] if side > 0 else [a,b,c,c,d,a]):
		t.set_normal(Vector3.FORWARD)
		t.add_vertex(pt)
	var slit := MeshInstance3D.new()
	slit.mesh = t.commit()
	parent.add_child(slit)

# Split wedge with a broad root, swept cutting edge and a beveled point.
func _chisel(p: Vector3,direction: Vector3,width: float,depth: float,body: Color,edge: Color) -> void:
	var axis := direction.normalized()
	var u := axis.cross(Vector3.BACK).normalized()
	var v := u.cross(axis)
	var base: Array[Vector3] = []
	var rib: Array[Vector3] = []
	for i in 5:
		var theta := TAU*float(i)/5.
		var pt := u*cos(theta)*width+v*sin(theta)*depth
		base.append(p+pt)
		rib.append(p+pt*.72+direction*.58+u*width*.16)
	var point := p+direction + u*width*.38-v*depth*.21
	for i in 5:
		var j := (i+1)%5
		var shade := body.darkened(float(i%3)*.10)
		_facet(base[i],base[j],rib[j],shade)
		_facet(base[i],rib[j],rib[i],shade.lightened(.07))
		_facet(rib[i],rib[j],point,edge.darkened(float(i%3)*.095))

# In the PC screenshot the ice monster is mostly pale, broad crystalline
# blocks with blue, shadowed joints and a few angular, swept fracture edges.
# Large smooth planes are important: avoid the old forest of thin spikes.
func _build_ice() -> Node3D:
	_rng.seed = 199909
	var root := Node3D.new()
	var b := _part(root,"Body",Vector3(0,.44,0))
	var frost := Color("d7edf7")
	var sky := Color("a4cfe5")
	var core := Color("526d96")
	var edge := Color("d9f5ff")
	var shade := Color("6989ad")
	_begin()
	_shard(Vector3(0,.06,.025),Vector3(.208,.159,.149),core,Vector3(.19,.08,0),8,.12)
	_shard(Vector3(0,.255,.035),Vector3(.297,.267,.217),frost,Vector3(.36,-.09,.05),9,.12)
	_shard(Vector3(0,.199,-.129),Vector3(.236,.176,.093),sky,Vector3(.18,.16,-.09),8,.09)
	# Two large diagonal ice plates and a broken summit behind the head.
	for side in [-1,1]:
		_shard(Vector3(side*.176,.246,.089),Vector3(.149,.192,.148),sky,Vector3(.31,.27*side,.44*side),8,.10)
		_shard(Vector3(side*.145,.355,.042),Vector3(.129,.125,.129),frost,Vector3(.21,-.19*side,.26*side),7,.10)
		_chisel(Vector3(side*.12,.391,.103),Vector3(side*.034,.105,.065),.062,.054,frost,edge)
	_shard(Vector3(-.018,.459,.113),Vector3(.118,.074,.127),edge,Vector3(.31,-.24,.15),7,.07)
	_bake(b,true)
	var head := _part(b,"Head",Vector3(0,.341,-.152))
	_begin()
	_shard(Vector3(0,.025,-.027),Vector3(.142,.124,.134),sky,Vector3(.09,.06,-.07),9,.10)
	_shard(Vector3(0,-.013,-.138),Vector3(.121,.045,.045),core,Vector3(.12,-.04,0),8,.07)
	for side in [-1,1]:
		_shard(Vector3(side*.08,.05,-.135),Vector3(.088,.041,.067),frost,Vector3(.13,.14*side,.31*side),7,.08)
		_shard(Vector3(side*.116,-.032,-.10),Vector3(.045,.065,.061),sky,Vector3(-.18,.15*side,.32*side),7,.08)
		_chisel(Vector3(side*.06,.102,.017),Vector3(side*.033,.07,.01),.05,.05,frost,edge)
	_bake(head,true)
	for side in [-1,1]:
		_eye(head,side,false,true)
		_eye(head,side,true,true)
	var jaw := _part(head,"Jaw",Vector3(0,-.047,-.055))
	_begin()
	_shard(Vector3(0,-.039,-.054),Vector3(.127,.055,.091),shade,Vector3(.09,.11,.015),8,.09)
	for i in 4:
		var x := (i-1.5)*.045
		_chisel(Vector3(x,-.018,-.131),Vector3(-x*.10,.044+.014*(i%2),-.013),.018,.019,frost,edge)
	_bake(jaw,true)
	for side in [-1,1]:
		var suffix := "L" if side<0 else "R"
		var arm := _part(b,"Arm"+suffix,Vector3(side*.237,.275,.001))
		_begin()
		_shard(Vector3(side*.086,.027,.014),Vector3(.172,.177,.155),frost,Vector3(.12,.13*side,.40*side),8,.09)
		_shard(Vector3(side*.126,-.121,.023),Vector3(.09,.147,.106),core,Vector3(.1,.07,-.12*side),7,.10)
		_shard(Vector3(side*.171,.062,.032),Vector3(.082,.083,.101),sky,Vector3(.31,-.3*side,.21*side),7,.11)
		_bake(arm,true)
		var lower := _part(arm,"Lower",Vector3(side*.124,-.221,.002))
		_begin()
		_shard(Vector3(side*.019,-.059,-.029),Vector3(.102,.144,.107),shade,Vector3(.28,.11*side,.14*side),8,.09)
		# Broad glacial slab for the hand and two broken angular fingertips.
		_shard(Vector3(side*.026,-.175,-.067),Vector3(.145,.121,.137),sky,Vector3(-.26,.19*side,-.17*side),7,.07)
		_shard(Vector3(side*.032,-.17,-.135),Vector3(.108,.102,.052),frost,Vector3(-.33,.16*side,.12),6,.075)
		for j in 3:
			var x := (j-1)*.063
			_chisel(Vector3(x,-.209,-.124),Vector3(x*.18,-.045,-.065+.01*(j%2)),.028,.026,sky,edge)
		_bake(lower,true)
		var leg := _part(b,"Leg"+suffix,Vector3(side*.143,0,.048))
		_begin()
		_shard(Vector3(side*.026,-.101,.015),Vector3(.119,.143,.12),shade,Vector3(-.25,.1,.18*side),8,.09)
		_shard(Vector3(side*.033,-.169,-.046),Vector3(.10,.096,.091),sky,Vector3(-.32,.17*side,.1),7,.09)
		_chisel(Vector3(side*.064,-.123,-.048),Vector3(side*.076,-.023,-.067),.046,.029,sky,edge)
		_bake(leg,true)
		var foot := _part(leg,"Foot",Vector3(side*.033,-.195,.021))
		_begin()
		_shard(Vector3(0,-.084,.018),Vector3(.101,.113,.113),core,Vector3(.22,.03,0),8,.09)
		_shard(Vector3(.011,-.15,-.078),Vector3(.126,.096,.158),sky,Vector3(.05,.13*side,0),8,.09)
		_shard(Vector3(.017,-.169,-.181),Vector3(.101,.054,.072),frost,Vector3(-.10,.23*side,.03),6,.06)
		_bake(foot,true)
	return root

# More upright, quick alternating strides than the rock creature. All timing
# is an authored animation driven by actual movement; no retail frame claim.
func pose_ice(model: Node3D,time_sec: float,distance: float,amount: float,warning: float,recoil: float=0.,meal_remaining:float=0.) -> void:
	var phase := distance*TAU/.82+float(model.get_meta("phase",0.))
	var breath := time_sec*2.7+float(model.get_meta("phase",0.))
	var stride := sin(phase)*amount
	var body := model.get_node("Body") as Node3D
	body.position.y = .445+.027*absf(sin(phase))*amount+.005*sin(breath)*(1.-amount)
	body.rotation = Vector3(.085+.045*amount-.11*warning-.14*recoil,.092*stride,-.076*stride)
	var head := body.get_node("Head") as Node3D
	head.rotation = Vector3(.013-.19*warning-.12*recoil+.025*sin(breath),-.085*stride,.018*stride)
	var jaw := head.get_node("Jaw") as Node3D
	jaw.rotation.x = -.03-.20*warning-.22*recoil
	for side in [-1,1]:
		var label := "L" if side<0 else "R"
		var arm := body.get_node("Arm"+label) as Node3D
		arm.rotation = Vector3(-.20+.40*stride*side-.30*warning-.25*recoil,.11*side,-.045*side-.11*recoil*side)
		var lower := arm.get_node("Lower") as Node3D
		lower.rotation.x = -.14-.18*stride*side-.30*warning-.21*recoil
		var leg := body.get_node("Leg"+label) as Node3D
		var step := sin(phase+(PI if side>0 else 0.))
		leg.rotation.x = .035-.41*step*amount
		var foot := leg.get_node("Foot") as Node3D
		foot.rotation.x = -.10+.31*step*amount
		foot.position.y = -.195+maxf(0.,cos(phase+(PI if side>0 else 0.)))*amount*.045
	if meal_remaining>0.:
		var age:=.90-meal_remaining
		var bend:=smoothstep(0.,.13,age)*(1.-smoothstep(.15,.43,age))
		var lift:=smoothstep(.08,.38,age)*(1.-smoothstep(.60,.90,age))
		body.rotation.x+=.43*bend-.10*lift
		body.position.y-=.10*bend
		head.rotation.x+=.34*bend-.12*lift
		jaw.rotation.x-=.40*smoothstep(.22,.40,age)*(1.-smoothstep(.53,.73,age))
		for label in ["L","R"]:
			var arm:=body.get_node("Arm"+label) as Node3D
			arm.rotation.x=lerpf(arm.rotation.x,-1.30,lift)
			arm.get_node("Lower").rotation.x=lerpf(arm.get_node("Lower").rotation.x,-.82,lift)

# Thick brow, stooped boulder torso, long elbow and massive fists:
# the 1999 Windows high-poly gameplay reference has a red recessed eye band
# and pale asymmetric teeth. All meshes and the stone surface are ours.
func _build_rock() -> Node3D:
	_rng.seed = 1999331
	var root := Node3D.new()
	var b := _part(root,"Body",Vector3(0,.44,0))
	var brown := Color("6b4c37")
	var face := Color("855d3f")
	var deep := Color("423026")
	var dark := Color("4d392f")
	_begin()
	_shard(Vector3(0,.058,.032),Vector3(.228,.169,.175),deep,Vector3(.22,.06,0),12)
	_shard(Vector3(0,.232,.063),Vector3(.32,.270,.228),brown,Vector3(.40,.02,.07),16,.14)
	_shard(Vector3(0,.21,-.105),Vector3(.263,.198,.14),dark,Vector3(.35,-.12,-.1),14,.15)
	for side in [-1,1]:
		_shard(Vector3(side*.176,.263,.103),Vector3(.173,.21,.172),face.darkened(.16),Vector3(.48,.13*side,.36*side),13,.14)
		_shard(Vector3(side*.171,.34,-.037),Vector3(.163,.132,.158),brown,Vector3(.26,.17*side,.36*side),12,.13)
		# Broad fault plates, not an array of little circular pebbles.
		for i in 3:
			_shard(Vector3(side*(.10+i*.059),.31+i*.022,.205-i*.019),Vector3(.084,.090,.042),brown.lightened(.11),Vector3(.42,.27*side,.38*side),9,.13)
	_bake(b)
	var head := _part(b,"Head",Vector3(0,.33,-.184))
	_begin()
	_shard(Vector3(0,.034,-.021),Vector3(.184,.164,.174),brown,Vector3(.15,-.05,-.03),15,.14)
	# Brow is split by a crack but overhangs one wide, recessed red opening.
	_shard(Vector3(0,-.013,-.156),Vector3(.146,.059,.059),deep,Vector3(.08,-.03,0),12,.09)
	for side in [-1,1]:
		_shard(Vector3(side*.089,.070,-.155),Vector3(.111,.065,.090),face,Vector3(.13,.12*side,.18*side),12,.11)
		_shard(Vector3(side*.142,-.039,-.111),Vector3(.065,.086,.090),brown,Vector3(-.2,.18*side,.23*side),10,.13)
		_shard(Vector3(side*.072,.139,.009),Vector3(.102,.058,.123),dark.lightened(.16),Vector3(.29,.30*side,.21*side),10,.14)
	_bake(head)
	# Eye slits are laid over the recess, angled under the heavy stone brow.
	for side in [-1,1]:
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		t.set_material(_red_visor)
		var a := Vector3(side*.014,.003,-.215)
		var c := Vector3(side*.126,.020,-.203)
		var d := Vector3(side*.114,-.017,-.209)
		var e := Vector3(side*.019,-.034,-.218)
		for pt in [a,c,d,a,d,e]:
			t.set_normal(Vector3.FORWARD)
			t.add_vertex(pt)
		var eye := MeshInstance3D.new()
		eye.mesh = t.commit()
		eye.name = "RedEye"+str(side)
		head.add_child(eye)
	var jaw := _part(head,"Jaw",Vector3(0,-.064,-.074))
	_begin()
	_shard(Vector3(0,-.037,-.048),Vector3(.147,.066,.103),dark,Vector3(.08,.14,.02),13,.13)
	_shard(Vector3(0,-.058,-.098),Vector3(.098,.039,.057),brown.lightened(.12),Vector3(.05,-.08,-.09),10)
	for side in [-1,1]:
		_chisel(Vector3(side*.088,-.005,-.132),Vector3(-side*.015,.082,-.008),.028,.026,Color("d6c6a2"),Color("e1d1b3"))
		_chisel(Vector3(side*.042,-.011,-.145),Vector3(-side*.003,.043,-.004),.019,.019,Color("c4b498"),Color("eadbc0"))
	_bake(jaw)
	for side in [-1,1]:
		var suffix := "L" if side < 0 else "R"
		var arm := _part(b,"Arm"+suffix,Vector3(side*.24,.279,.012))
		_begin()
		_shard(Vector3(side*.076,-.014,-.008),Vector3(.173,.173,.162),brown,Vector3(.17,-.23*side,.46*side),15,.13)
		_shard(Vector3(side*.127,-.11,.034),Vector3(.117,.157,.129),dark,Vector3(.08,.09,.13*side),12)
		_shard(Vector3(side*.147,.035,.025),Vector3(.092,.123,.14),face.darkened(.11),Vector3(.24,.18*side,.37*side),11,.14)
		_bake(arm)
		var lower := _part(arm,"Lower",Vector3(side*.115,-.226,.002))
		_begin()
		_shard(Vector3(side*.020,-.067,-.036),Vector3(.125,.159,.124),brown,Vector3(.19,.16*side,.17*side),14,.14)
		# The big asymmetrical stone fists are prominent at knee height.
		_shard(Vector3(side*.016,-.191,-.065),Vector3(.158,.136,.147),face,Vector3(-.22,.13*side,-.21*side),16,.12)
		for j in 3:
			var x := (j-1)*.075
			_shard(Vector3(x,-.213,-.160+absf(x)*.25),Vector3(.043,.061,.067),brown,Vector3(-.37,.07,j*.11),9,.12)
		_shard(Vector3(-side*.102,-.165,-.110),Vector3(.058,.080,.072),dark.lightened(.12),Vector3(.22,.12,.32*side),10)
		_bake(lower)
		var leg := _part(b,"Leg"+suffix,Vector3(side*.153,.00,.055))
		_begin()
		_shard(Vector3(side*.021,-.085,.024),Vector3(.136,.155,.137),brown,Vector3(-.29,.10,.18*side),13,.14)
		_shard(Vector3(side*.025,-.174,-.038),Vector3(.105,.093,.106),dark,Vector3(-.24,.15*side,.1),10)
		_bake(leg)
		var foot := _part(leg,"Foot",Vector3(side*.025,-.195,.021))
		_begin()
		_shard(Vector3(0,-.085,.023),Vector3(.116,.111,.126),deep,Vector3(.19,.07,0),12)
		_shard(Vector3(.01,-.155,-.075),Vector3(.144,.087,.176),brown,Vector3(.025,.15*side,0),14,.11)
		for j in 3:
			_shard(Vector3((j-1)*.073,-.164,-.191),Vector3(.051,.051,.056),face.darkened(.13),Vector3(.04,.12*side,0),9,.12)
		_bake(foot)
	return root

# A continuous weighted shuffle driven by travelled distance. The state
# transitions return to the same neutral shape without restarting the gait.
func pose_rock(model: Node3D, time_sec: float, distance: float, amount: float, warning: float,meal_remaining:float=0.) -> void:
	var phase := distance*TAU/.92 + float(model.get_meta("phase",0.0))
	var breath := time_sec*2.05 + float(model.get_meta("phase",0.0))
	var stride := sin(phase)*amount
	var body := model.get_node("Body") as Node3D
	body.position.y = .445 + .018*amount*absf(sin(phase)) + .005*sin(breath)*(1.-amount) - .025*warning
	body.rotation = Vector3(.18+.045*cos(phase*2.)*amount-.11*warning,.075*stride,-.08*stride)
	var head := body.get_node("Head") as Node3D
	head.rotation = Vector3(.015+.025*sin(breath)-.25*warning,-.045*stride,.018*stride)
	var jaw := head.get_node("Jaw") as Node3D
	jaw.rotation.x = -.025-.16*warning-.035*warning*sin(breath)
	for side in [-1,1]:
		var eye:=head.get_node("RedEye"+str(side)) as Node3D
		eye.scale.y=1.
		eye.visible=true
		var label := "L" if side<0 else "R"
		var arm := body.get_node("Arm"+label) as Node3D
		arm.rotation = Vector3(-.26 + .32*stride*side-.44*warning,.13*side,-.06*side-.09*side*warning)
		var lower := arm.get_node("Lower") as Node3D
		lower.rotation.x = -.24-.09*stride*side-.33*warning
		var leg := body.get_node("Leg"+label) as Node3D
		var step := sin(phase+(PI if side>0 else 0.))
		leg.rotation.x = .035 - .35*step*amount
		var foot := leg.get_node("Foot") as Node3D
		foot.rotation.x = -.13+.28*step*amount
		# The support foot stays low while only the swinging foot lifts.
		foot.position.y = -.195 + maxf(0.,cos(phase+(PI if side>0 else 0.)))*amount*.043

	if meal_remaining>0.:
		var age:=.90-meal_remaining
		var bend:=smoothstep(0.,.16,age)*(1.-smoothstep(.15,.43,age))
		var lift:=smoothstep(.08,.38,age)*(1.-smoothstep(.60,.90,age))
		body.rotation.x+=.39*bend-.14*lift
		body.position.y-=.14*bend
		head.rotation.x+=.31*bend-.15*lift
		jaw.rotation.x-=.40*smoothstep(.22,.40,age)*(1.-smoothstep(.53,.73,age))
		for label in ["L","R"]:
			var arm:=body.get_node("Arm"+label) as Node3D
			arm.rotation.x=lerpf(arm.rotation.x,-1.34,lift)
			arm.get_node("Lower").rotation.x=lerpf(arm.get_node("Lower").rotation.x,-.82,lift)

# Original PC STAMP activity: authored body weight shifts onto one foot,
# the other rises, drives down at contact and settles before walking again.
func pose_road_stamp(model:Node3D,progress:float)->void:
	var u:=clampf(progress,0.,1.)
	pose_rock(model,0.,0.,0.,0.)
	var lift:=smoothstep(.02,.31,u)*(1.-smoothstep(.31,.394,u))
	var hit:=smoothstep(.31,.394,u)*(1.-smoothstep(.48,.88,u))
	var body:=model.get_node("Body") as Node3D
	body.position.y=.445+.055*lift-.048*hit
	body.rotation=Vector3(.18-.18*lift+.23*hit,0.,-.12*lift+.045*hit)
	var head:=body.get_node("Head") as Node3D
	head.rotation.x=.015+.15*lift-.19*hit
	head.get_node("Jaw").rotation.x=-.025-.20*hit
	var right:=body.get_node("LegR") as Node3D
	right.rotation.x=.035-.73*lift+.14*hit
	var foot:=right.get_node("Foot") as Node3D
	foot.position.y=-.195+.16*lift
	foot.rotation.x=-.13+.48*lift-.04*hit
	var left:=body.get_node("LegL") as Node3D
	left.rotation.x=.035+.17*lift-.055*hit
	for side in [-1,1]:
		var arm:=body.get_node("Arm"+("L" if side<0 else "R")) as Node3D
		arm.rotation.x=-.26+.26*lift-.35*hit
		arm.rotation.z=-.06*side-.12*side*lift
	model.set_meta("road_stamp_progress",u)

# Authored asymmetric swipe referenced to the original PC swipe activity.
# The arm contacts the store at 0.42/.72 of the real strike interval, then
# recoils; the simulation emits the real damage/sound once at that instant.
func pose_store_strike(model:Node3D,progress:float)->void:
	var u:=clampf(progress,0.,1.)
	pose_rock(model,0.,0.,0.,0.)
	var wind:=smoothstep(0.,.26,u)*(1.-smoothstep(.26,.58,u))
	var hit:=smoothstep(.28,.58333,u)*(1.-smoothstep(.64,1.,u))
	var body:=model.get_node("Body") as Node3D
	body.rotation=Vector3(.18+.13*wind-.38*hit,-.23*wind+.22*hit,-.075*wind+.05*hit)
	body.position.y=.445+.026*wind-.021*hit
	var head:=body.get_node("Head") as Node3D
	head.rotation.x=.015-.10*wind+.25*hit
	head.rotation.y=.18*wind-.12*hit
	head.get_node("Jaw").rotation.x=-.025-.15*wind-.16*hit
	var arm:=body.get_node("ArmR") as Node3D
	arm.rotation=Vector3(-.26-.64*wind+1.55*hit,.13-.25*wind-.17*hit,-.06-.18*hit)
	arm.get_node("Lower").rotation.x=-.24-.31*wind+.37*hit
	var brace:=body.get_node("ArmL") as Node3D
	brace.rotation.x=-.26+.26*wind+.18*hit
	brace.rotation.z=.06+.06*wind
	var leg:=body.get_node("LegR") as Node3D
	leg.rotation.x=.035+.17*wind-.12*hit
	model.set_meta("store_strike_progress",u)

# Authored from the PC emergefromwall and emergefromwall_Rocks activities.
# The body braces, pushes both fists forward, then straightens on the floor.
func pose_wall_emerge(model:Node3D,progress:float)->void:
	var u:=clampf(progress,0.,1.)
	pose_rock(model,0.,0.,0.,0.)
	var thrust:=smoothstep(.13,.43,u)*(1.-smoothstep(.69,1.,u))
	var rise:=smoothstep(.38,.96,u)
	var body:=model.get_node("Body") as Node3D
	body.position.y=lerpf(.29,.445,rise)
	body.rotation.x=lerpf(.47,.18,rise)-.15*thrust
	var head:=body.get_node("Head") as Node3D
	head.rotation.x=lerpf(.32,.015,rise)-.22*thrust
	head.get_node("Jaw").rotation.x=-.025-.35*thrust
	for side in [-1,1]:
		var arm:=body.get_node("Arm"+("L" if side<0 else "R")) as Node3D
		arm.rotation.x=lerpf(arm.rotation.x,-1.15,thrust)
		arm.rotation.z-=.20*side*thrust
		arm.get_node("Lower").rotation.x=lerpf(-.24,-.56,thrust)
		var leg:=body.get_node("Leg"+("L" if side<0 else "R")) as Node3D
		leg.rotation.x+=.22*(1.-rise)*(1. if side<0 else -1.)
	model.set_meta("wall_emerge_progress",u)

# Preplaced monsters use a folded resting shape, then unfold in their
# existing warning window. Authored from the PC UNCURL/Wake_up activity names,
# not a claim about retail animation frames. Feet stay near the ground.
func pose_den_rock(model: Node3D, time_sec: float, distance: float, amount: float, curled: float) -> void:
	pose_rock(model,time_sec,distance,amount,0.)
	var c:=clampf(curled,0.,1.)
	var body:=model.get_node("Body") as Node3D
	body.position.y=lerpf(body.position.y,.30,c)
	body.rotation.x=lerpf(body.rotation.x,.53,c)
	body.rotation.z*=1.-c
	var head:=body.get_node("Head") as Node3D
	head.rotation.x=lerpf(head.rotation.x,.65,c)
	head.rotation.y*=1.-c
	head.rotation.z*=1.-c
	var jaw:=head.get_node("Jaw") as Node3D
	jaw.rotation.x=lerpf(jaw.rotation.x,.06,c)
	for side in [-1,1]:
		var eye:=head.get_node("RedEye"+str(side)) as Node3D
		var awake:=1.-smoothstep(.42,.93,c)
		eye.scale.y=maxf(.02,awake)
		eye.visible=awake>.02
		var label:="L" if side<0 else "R"
		var arm:=body.get_node("Arm"+label) as Node3D
		arm.rotation.x=lerpf(arm.rotation.x,-.82,c)
		arm.rotation.y=lerpf(arm.rotation.y,-.32*side,c)
		arm.rotation.z=lerpf(arm.rotation.z,.17*side,c)
		var lower:=arm.get_node("Lower") as Node3D
		lower.rotation.x=lerpf(lower.rotation.x,-.85,c)
		var leg:=body.get_node("Leg"+label) as Node3D
		leg.rotation.x=lerpf(leg.rotation.x,-.48,c)
		var foot:=leg.get_node("Foot") as Node3D
		foot.rotation.x=lerpf(foot.rotation.x,.05,c)
		foot.position.y=lerpf(foot.position.y,-.195,c)
	model.set_meta("den_curl",c)

func monster(seed: int = 0, kind: String = "rock") -> Node3D:
	var prototype: Node3D
	if kind in ["ice","ice_monster"]:
		if _ice_prototype == null:
			_ice_prototype = _build_ice()
		prototype = _ice_prototype
	elif kind in ["lava","lava_monster"]:
		if _lava_prototype == null:
			_lava_prototype = _build_lava()
		prototype = _lava_prototype
	else:
		if _prototype == null:
			_prototype = _build_rock()
		prototype = _prototype
	var n := prototype.duplicate() as Node3D
	n.set_meta("phase",float(posmod(seed,137))*.447)
	n.set_meta("rock_pose",kind not in ["ice","ice_monster","lava","lava_monster"])
	n.scale *= 0.94 + float(posmod(seed,17))*.006
	if n.get_meta("rock_pose"):
		pose_rock(n,0.,0.,0.,0.)
	elif kind in ["ice","ice_monster"]:
		pose_ice(n,0.,0.,0.,0.)
	else:
		# Each creature owns its active heat clock; no wall-clock scrolling.
		var material := _lava_material.duplicate() as ShaderMaterial
		for child in n.find_children("*","MeshInstance3D",true,false):
			var mesh := child as MeshInstance3D
			if mesh.material_override == _lava_material:
				mesh.material_override = material
		n.set_meta("lava_surface",material)
		n.scale *= 1.08
		pose_lava(n,0.,0.,0.,0.)
	return n

func pose(model: Node3D, time_sec: float, state: String = "idle") -> void:
	var breath := time_sec*3.4 + float(model.get_meta("phase",0.0))
	var walk := state in ["walk","walking","moving","chase","chasing","seeking"]
	var attack := state in ["attack","attacking","smash","smashing"]
	var eat := state in ["eat","eating","feeding","consume","consuming"]
	var stride := sin(time_sec*8.6+float(model.get_meta("phase",0.0))) if walk else 0.0
	var swing := pow(.5+.5*sin(time_sec*8.5), 1.32) if attack else 0.0
	var body := model.get_node("Body") as Node3D
	body.position.y = .445 + (.044*absf(stride) if walk else .012*sin(breath)) - swing*.085
	body.rotation = Vector3(.10 + .17*swing + (.23 if eat else 0.0),.095*stride,-.08*stride)
	var head := body.get_node("Head") as Node3D
	head.rotation = Vector3(-.13 + .15*swing + (.12*sin(time_sec*10.) if eat else .04*sin(breath*.67)),.09*cos(breath*.47),.02*cos(breath*.91))
	var jaw := head.get_node("Jaw") as Node3D
	jaw.rotation.x = -(.14+.14*sin(time_sec*24.)) if eat else -.28*swing
	for side in [-1,1]:
		var label := "L" if side < 0 else "R"
		var arm := body.get_node("Arm"+label) as Node3D
		arm.rotation = Vector3(-.17 + stride*.58*side - swing*(1.9 if side==1 else .9) - (.73 if eat else 0.0),.13*side,-.08*side)
		var lower := arm.get_node("Lower") as Node3D
		lower.rotation.x = .18 - .22*absf(stride) - (.65 if eat else .3*swing)
		var leg := body.get_node("Leg"+label) as Node3D
		leg.rotation.x = .07 - stride*.38*side + .25*swing
		var foot := leg.get_node("Foot") as Node3D
		foot.rotation.x = -.16 + stride*.23*side - .15*swing

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_prototype):
		_prototype.free()
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_ice_prototype):
		_ice_prototype.free()
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_lava_prototype):
		_lava_prototype.free()

# Colour Windows manual pp. 83–84: taller heavy basalt figure, along
# the whole body orange/yellow molten fractures, pale tusks and toes;
# notably no chimney-shaped vents or ornamental horns.
func _bake_ivory(parent: Node3D) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _tool.commit()
	mesh.material_override = _ivory
	parent.add_child(mesh)

func _build_lava() -> Node3D:
	_rng.seed = 19841999
	var root := Node3D.new()
	var b := _part(root,"Body",Vector3(0,.52,0))
	var basalt := Color("292328",0.)
	var auburn := Color("4a2421",0.)
	var seam := Color("6b2a1a",.8)
	var dark := Color("261d20",0.)
	var gold := Color("c2a87b")
	_begin()
	_shard(Vector3(0,.053,.027),Vector3(.228,.169,.160),seam,Vector3(.15,.06,0),12,.13)
	_shard(Vector3(0,.246,.089),Vector3(.322,.265,.216),basalt,Vector3(.31,.03,.035),15,.14)
	_shard(Vector3(0,.193,-.127),Vector3(.244,.199,.112),auburn,Vector3(.16,.06,-.08),13,.14)
	for side in [-1,1]:
		_shard(Vector3(side*.176,.263,.077),Vector3(.179,.196,.185),basalt,Vector3(.31,.16*side,.34*side),13,.13)
		_shard(Vector3(side*.17,.35,-.061),Vector3(.151,.129,.15),auburn,Vector3(.32,.23*side,.3*side),12,.14)
		_shard(Vector3(side*.082,.32,.222),Vector3(.105,.114,.049),dark,Vector3(.16,.21*side,.26*side),9,.12)
	_bake(b,false,true)
	var head := _part(b,"Head",Vector3(0,.402,-.139))
	_begin()
	_shard(Vector3(0,.035,-.028),Vector3(.171,.164,.151),basalt,Vector3(.12,.06,-.07),14,.14)
	_shard(Vector3(0,.139,.016),Vector3(.135,.070,.133),dark,Vector3(.24,.09,.13),11,.15)
	_shard(Vector3(0,-.013,-.142),Vector3(.126,.052,.053),seam,Vector3(.1,-.03,.01),10,.07)
	for side in [-1,1]:
		_shard(Vector3(side*.080,.065,-.151),Vector3(.096,.057,.068),auburn,Vector3(.16,-.21*side,.29*side),11,.11)
		_shard(Vector3(side*.132,-.039,-.108),Vector3(.059,.080,.072),basalt,Vector3(-.2,.09,.23*side),10,.13)
	_bake(head,false,true)
	for side in [-1,1]:
		var t:=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		t.set_material(_lava_eye)
		var a:=Vector3(side*.024,.011,-.205)
		var c:=Vector3(side*.106,.034,-.195)
		var d:=Vector3(side*.111,-.008,-.199)
		var e:=Vector3(side*.039,-.027,-.208)
		for pt in [a,c,d,a,d,e]:
			t.set_normal(Vector3.FORWARD)
			t.add_vertex(pt)
		var eye:=MeshInstance3D.new()
		eye.mesh=t.commit()
		eye.name="LavaEye"+str(side)
		head.add_child(eye)
	var jaw:=_part(head,"Jaw",Vector3(0,-.066,-.061))
	_begin()
	_shard(Vector3(0,-.045,-.061),Vector3(.147,.077,.100),basalt,Vector3(.11,.06,.02),13,.12)
	_shard(Vector3(0,-.013,-.115),Vector3(.113,.021,.040),seam,Vector3(.08,-.05,0),9,.07)
	_bake(jaw,false,true)
	_begin()
	for side in [-1,1]:
		_chisel(Vector3(side*.103,-.012,-.131),Vector3(-side*.012,.082,-.006),.031,.029,gold,gold.lightened(.08))
		_chisel(Vector3(side*.046,-.016,-.148),Vector3(0,.037,-.004),.017,.015,gold,gold)
	_bake_ivory(jaw)
	for side in [-1,1]:
		var label:="L" if side<0 else "R"
		var arm:=_part(b,"Arm"+label,Vector3(side*.259,.287,.002))
		_begin()
		_shard(Vector3(side*.084,-.014,.011),Vector3(.176,.173,.159),basalt,Vector3(.1,.19*side,.43*side),15,.13)
		_shard(Vector3(side*.131,-.139,.034),Vector3(.107,.176,.124),auburn,Vector3(.11,.09,.17*side),12,.13)
		_bake(arm,false,true)
		var lower:=_part(arm,"Lower",Vector3(side*.121,-.265,.004))
		_begin()
		_shard(Vector3(side*.021,-.085,-.029),Vector3(.115,.157,.111),auburn,Vector3(.12,.17*side,.13*side),12,.12)
		_shard(Vector3(side*.017,-.223,-.06),Vector3(.143,.118,.123),basalt,Vector3(-.12,.20*side,-.17*side),14,.13)
		for j in 3:
			_shard(Vector3((j-1)*.071,-.235,-.150),Vector3(.047,.058,.065),dark,Vector3(-.37,.06,j*.1),9,.12)
		_bake(lower,false,true)
		_begin()
		for j in 2:
			var x:float=(float(j)-.5)*.064
			_chisel(Vector3(x,-.25,-.155),Vector3(x*.12,-.029,-.039),.021,.023,gold,gold)
		_bake_ivory(lower)
		var leg:=_part(b,"Leg"+label,Vector3(side*.158,.009,.056))
		_begin()
		_shard(Vector3(side*.026,-.114,.012),Vector3(.136,.172,.137),basalt,Vector3(-.26,.14,.21*side),13,.13)
		_shard(Vector3(side*.026,-.221,-.038),Vector3(.111,.107,.102),auburn,Vector3(-.28,.13*side,.11),11,.12)
		_bake(leg,false,true)
		var foot:=_part(leg,"Foot",Vector3(side*.034,-.237,.027))
		_begin()
		_shard(Vector3(.009,-.092,.014),Vector3(.108,.151,.117),dark,Vector3(.16,.08,.04),12,.12)
		_shard(Vector3(.016,-.185,-.076),Vector3(.142,.092,.171),basalt,Vector3(.02,.17*side,.05),14,.12)
		for j in 3:
			_shard(Vector3((j-1)*.074,-.193,-.18),Vector3(.049,.052,.057),auburn,Vector3(.05,.17*side,.06*j),9,.10)
		_bake(foot,false,true)
		_begin()
		for j in 3:
			var x:float=(float(j)-1.)*.074
			_chisel(Vector3(x,-.184,-.198),Vector3(x*.12,-.035,-.048),.027,.023,gold,gold.lightened(.09))
		_bake_ivory(foot)
	return root

# Massy exaggerated stride and a forward lean; heat and movement are driven
# by the real active actor clock, not a timer that runs during pause.
func pose_lava(model:Node3D,time_sec:float,distance:float,amount:float,warning:float,recoil:float=0.,meal_remaining:float=0.) -> void:
	var phase:=distance*TAU/1.03+float(model.get_meta("phase",0.))
	var breath:=time_sec*1.95+float(model.get_meta("phase",0.))
	var stride:=sin(phase)*amount
	var body:=model.get_node("Body") as Node3D
	body.position.y=.515+.021*absf(sin(phase))*amount+.005*sin(breath)*(1.-amount)-.024*warning
	body.rotation=Vector3(.14+.053*cos(phase*2.)*amount-.11*warning-.13*recoil,.102*stride,-.077*stride)
	var head:=body.get_node("Head") as Node3D
	head.rotation=Vector3(.018-.19*warning-.13*recoil+.021*sin(breath),-.064*stride,.018*stride)
	(body.get_node("Head/Jaw") as Node3D).rotation.x=-.028-.19*warning-.17*recoil
	for side in [-1,1]:
		var eye:=head.get_node("LavaEye"+str(side)) as Node3D
		eye.visible=true
		eye.scale.y=1.
		var label:="L" if side<0 else "R"
		var arm:=body.get_node("Arm"+label) as Node3D
		arm.rotation=Vector3(-.15+.37*stride*side-.33*warning-.27*recoil,.11*side,-.041*side-.12*recoil*side)
		(arm.get_node("Lower") as Node3D).rotation.x=-.12-.13*stride*side-.29*warning-.22*recoil
		var leg:=body.get_node("Leg"+label) as Node3D
		var step:=sin(phase+(PI if side>0 else 0.))
		leg.rotation.x=.021-.37*step*amount
		var foot:=leg.get_node("Foot") as Node3D
		foot.rotation.x=-.10+.29*step*amount
		foot.position.y=-.237+maxf(0.,cos(phase+(PI if side>0 else 0.)))*amount*.049
	if meal_remaining>0.:
		var age:=.90-meal_remaining
		var bend:=smoothstep(0.,.16,age)*(1.-smoothstep(.15,.43,age))
		var lift:=smoothstep(.08,.38,age)*(1.-smoothstep(.60,.90,age))
		body.rotation.x+=.43*bend-.14*lift
		body.position.y-=.14*bend
		head.rotation.x+=.32*bend-.16*lift
		(body.get_node("Head/Jaw") as Node3D).rotation.x-=.40*smoothstep(.22,.40,age)*(1.-smoothstep(.53,.73,age))
		for label in ["L","R"]:
			var arm:=body.get_node("Arm"+label) as Node3D
			arm.rotation.x=lerpf(arm.rotation.x,-1.34,lift)
			arm.get_node("Lower").rotation.x=lerpf(arm.get_node("Lower").rotation.x,-.82,lift)
	var material:ShaderMaterial=model.get_meta("lava_surface")
	material.set_shader_parameter("heat_clock",time_sec)

# In a genuine lava den the folded basalt body can sit partly below the
# surface. Uncurl during the existing warning, not a second spawn timer.
# The same pose on the last retreat step gives a visible sink into the pool.
func pose_den_lava(model:Node3D,time_sec:float,distance:float,amount:float,curled:float)->void:
	pose_lava(model,time_sec,distance,amount,0.)
	var c:=clampf(curled,0.,1.)
	var body:=model.get_node("Body") as Node3D
	body.position.y=lerpf(body.position.y,.095,c)
	body.rotation.x=lerpf(body.rotation.x,.52,c)
	body.rotation.z*=1.-c
	var head:=body.get_node("Head") as Node3D
	head.rotation.x=lerpf(head.rotation.x,.54,c)
	head.rotation.y*=1.-c
	(head.get_node("Jaw") as Node3D).rotation.x=lerpf(-.028,.05,c)
	for side in [-1,1]:
		var eye:=head.get_node("LavaEye"+str(side)) as Node3D
		var awake:=1.-smoothstep(.42,.93,c)
		eye.visible=awake>.02
		eye.scale.y=maxf(.02,awake)
		var label:="L" if side<0 else "R"
		var arm:=body.get_node("Arm"+label) as Node3D
		arm.rotation=arm.rotation.lerp(Vector3(-.72,-.25*side,.10*side),c)
		var lower:=arm.get_node("Lower") as Node3D
		lower.rotation.x=lerpf(lower.rotation.x,-.77,c)
		var leg:=body.get_node("Leg"+label) as Node3D
		leg.rotation.x=lerpf(leg.rotation.x,-.42,c)
		var foot:=leg.get_node("Foot") as Node3D
		foot.rotation.x=lerpf(foot.rotation.x,.01,c)
		foot.position.y=lerpf(foot.position.y,-.237,c)
	model.set_meta("lava_den_curl",c)

# PC Shock_2 activity: authored, brief recoil as the actual monster is
# repelled. Reset the gait pose first so a repaint or pause never accumulates
# offsets; the actor's authoritative position and movement are unchanged.
func pose_fence_shock(model:Node3D,kind:String,progress:float)->void:
	var u:=clampf(progress,0.,1.)
	var clock:float=model.get_meta("rock_pose_clock",0.)
	var travel:float=model.get_meta("rock_travel",0.)
	var gait:float=model.get_meta("rock_amount",0.)
	if kind=="ice":pose_ice(model,clock,travel,gait,0.)
	elif kind=="lava":pose_lava(model,clock,travel,gait,0.)
	else:pose_rock(model,clock,travel,gait,0.)
	var shock:=smoothstep(0.,.10,u)*(1.-smoothstep(.38,1.,u))
	var jolt:=sin(u*TAU*3.0)*shock
	var body:=model.get_node("Body") as Node3D
	body.rotation.x=lerpf(body.rotation.x,-.20,shock)
	body.rotation.z=lerpf(body.rotation.z,.065*jolt,shock)
	body.position.y+=.045*shock
	var head:=body.get_node("Head") as Node3D
	head.rotation.x=lerpf(head.rotation.x,-.24,shock)
	head.get_node("Jaw").rotation.x=lerpf(head.get_node("Jaw").rotation.x,-.34,shock)
	for side in [-1,1]:
		var label:="L" if side<0 else "R"
		var arm:=body.get_node("Arm"+label) as Node3D
		arm.rotation.x=lerpf(arm.rotation.x,-.78+.14*jolt*side,shock)
		arm.rotation.z=lerpf(arm.rotation.z,-.46*side,shock)
		arm.get_node("Lower").rotation.x=lerpf(arm.get_node("Lower").rotation.x,-.66,shock)
	model.set_meta("fence_shock_progress",u)

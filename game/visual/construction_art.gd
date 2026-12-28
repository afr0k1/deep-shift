extends RefCounted

# Small transient work site built with the same chamfered shells and finishes
# as the finished structures. Assembly counts are capped visually, not in sim.
const Geometry = preload("res://game/visual/industrial_art.gd")
const PAD_FIELD=preload("res://game/visual/pad_arrival_floor.gdshader")
const CargoArt = preload("res://game/visual/pile_art.gd")
const Y = Vector3.UP
const Z = Vector3.BACK
var geom = Geometry.new()
var cache = {}
var _cargo := CargoArt.new()
var _fallback_stud: ArrayMesh
var _effects: Dictionary = {}
var _barrier_parts: Dictionary = {}

func site(kind: String, delivered: int, total: int, ore: int = -1, studs: int = 0, factory: Callable = Callable()) -> Node3D:
	var target := maxi(1,total)
	var done := clampi(delivered,0,target)
	var stage = mini(4,int(floor(4.0*done/target)))
	var key = [kind,stage]
	if not cache.has(key):
		if geom.mats.is_empty(): geom._materials()
		geom.buckets.clear()
		geom._h(0,Y*.038,.921,.068,.921,.086)
		geom._h(1,Y*.078,.891,.033,.89,.075)
		geom._h(0,Y*.094,.747,.017,.737,.063)
		for s in [-1,1]:
			geom._stripes(Vector3(0,.1,s*.404),.58,.073)
			for t in [-1,1]:
				var p = Vector3(s*.326,.115,t*.322)
				geom._disc(1,p,.054,.03,Y,8)
				geom._disc(0,p+Y*.018,.033,.018,Y,8)
				geom._disc(4,p+Y*.029,.017,.012,Y,6)
		if kind == "teleport_pad":
			geom._h(1,Y*.112,.63,.03,.62,.028)
			geom._h(4,Y*.130,.55,.013,.54,.022)
		elif kind == "power_station":
			geom._disc(1,Y*.112,.238,.03,Y,8)
			geom._disc(0,Y*.13,.190,.023,Y,8)
		else:
			geom._h(1,Y*.119,.535,.033,.384,.04)
			geom._h(0,Y*.14,.491,.021,.339,.032)
		# Independent amber beacon and four progress pips on the status rail.
		geom._h(2,Vector3(0,.206,-.377),.45,.16,.098,.029)
		geom._h(0,Vector3(0,.234,-.325),.377,.08,.025,.009)
		for i in 4:
			geom._h(6 if i<stage else 1,Vector3((i-1.5)*.076,.233,-.309),.048,.036,.012,.008)
		geom._disc(0,Vector3(.191,.298,-.374),.047,.031)
		geom._disc(7,Vector3(.191,.325,-.374),.035,.037)
		var mesh = ArrayMesh.new()
		for st in geom.buckets.values():
			st.index()
			st.commit(mesh)
		cache[key] = mesh
		geom.buckets.clear()
	var node = MeshInstance3D.new()
	node.name = "Construction"
	node.mesh = cache[key]
	node.set_meta("pick_extents",Vector3(.921,.40,.921))
	if kind!="road":
		for side in [-1,1]:
			var rail:=_barrier()
			rail.name="BarrierLeft" if side<0 else "BarrierRight"
			# Perpendicular left/rear boundaries leave the +Z entry and its
			# adjacent side open to the crew, as on the Path To Power site.
			rail.position=Vector3(-.406,.097,0) if side<0 else Vector3(0,.097,-.406)
			rail.rotation.y=0. if side<0 else -PI*.5
			node.add_child(rail)
	if done > 0:
		var ore_count := mini(done,target if ore < 0 else maxi(0,ore))
		var stud_count := mini(maxi(0,studs),done-ore_count)
		var crystal_count := done-ore_count-stud_count
		var stock := Node3D.new()
		stock.name = "Delivered"
		node.add_child(stock)
		var best: Node3D
		best = _stock(stock,"ore",ore_count,factory,best)
		best = _stock(stock,"stud",stud_count,factory,best)
		best = _stock(stock,"crystal",crystal_count,factory,best)
		if best != null: node.set_meta("last_deposit",best)
	return node

# Red / yellow moulded feet and a nested stripe rail, authored from the PC
# barrier's distinct posts and telescoping carry/place asset names.
# A reserved equipment drop spot, not a mineral building foundation.
func equipment_drop_marker()->Node3D:
	var key:="equipment_drop_marker"
	if not cache.has(key):
		if geom.mats.is_empty():geom._materials()
		geom.buckets.clear()
		for x in [-1,1]:
			for z in [-1,1]:
				geom._h(2,Vector3(x*.31,.006,z*.40),.20,.012,.043,.005)
				geom._h(2,Vector3(x*.39,.006,z*.32),.043,.012,.20,.005)
		var mesh:=ArrayMesh.new()
		for st in geom.buckets.values():st.index();st.commit(mesh)
		cache[key]=mesh
	var mark:=MeshInstance3D.new();mark.mesh=cache[key];mark.name="DeliveryMark"
	mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark

func carried_barrier()->Node3D:
	if geom.mats.is_empty():geom._materials()
	var part:=_barrier(false)
	pose_barrier(part,0.)
	part.scale=Vector3.ONE*.76
	return part

func _barrier(installed:=true)->Node3D:
	var root:=Node3D.new()
	for name in ["Beam","RedPost","YellowPost","RedSlider","YellowSlider"]:
		var part:=MeshInstance3D.new()
		part.name=name
		part.mesh=_barrier_part(name,installed)
		root.add_child(part)
	pose_barrier(root,1.)
	return root

func _barrier_part(part:String,installed:bool)->ArrayMesh:
	# A folded post has the same housing but a cold lens. The rest of
	# the kit shares meshes between installed and carried configurations.
	var key:=part+"_cold" if not installed and part.ends_with("Post") else part
	if _barrier_parts.has(key):return _barrier_parts[key]
	if geom.mats.size()==Geometry.PAINT.size():
		var red:=StandardMaterial3D.new()
		red.albedo_color=Color("ba432b")
		red.roughness=.44
		red.metallic=.18
		geom.mats.append(red)
		var amber:=StandardMaterial3D.new()
		amber.resource_name="InstalledAmberLens"
		amber.albedo_color=Color("f9bb51")
		amber.roughness=.29
		amber.emission_enabled=true
		amber.emission=Color("ffb446")
		amber.emission_energy_multiplier=.72
		geom.mats.append(amber)
		var cold:=StandardMaterial3D.new()
		cold.resource_name="UnpoweredAmberLens"
		cold.albedo_color=Color("835126")
		cold.roughness=.34
		geom.mats.append(cold)
	geom.buckets.clear()
	if part=="Beam":
		geom._h(0,Vector3(0,.204,0),.066,.068,.236,.012)
		geom._h(3,Vector3(-.037,.205,0),.017,.043,.194,.005)
		for a in [-1.,0.,1.]:
			geom._h(0,Vector3(-.047,.204,a*.054),.007,.039,.025,.002,Basis(Vector3.RIGHT,.46))
		geom._h(1,Vector3(.038,.204,0),.018,.034,.197,.005)
		geom._h(3,Vector3(0,.239,0),.052,.008,.226,.003)
	elif part.ends_with("Slider"):
		geom._h(1,Vector3(0,.207,0),.035,.037,.234,.006)
		geom._h(3,Vector3(-.020,.21,0),.011,.025,.211,.003)
		geom._h(3,Vector3(0,.228,0),.031,.007,.224,.002)
		for a in [-1.,0.,1.]:
			geom._h(0,Vector3(-.027,.211,a*.064),.004,.024,.024,.001,Basis(Vector3.RIGHT,.44))
	else:
		var color:=10 if part=="RedPost" else 3
		geom._h(0,Vector3(0,.021,0),.100,.041,.105,.014)
		geom._h(1,Vector3(0,.052,0),.086,.027,.090,.010)
		geom._h(color,Vector3(0,.154,0),.078,.185,.076,.008)
		geom._h(0,Vector3(0,.125,0),.083,.036,.082,.007)
		geom._h(color,Vector3(0,.251,0),.079,.023,.079,.006)
		geom._h(0,Vector3(0,.268,0),.084,.019,.082,.006)
		# Small metal socket under a rounded, fluted amber cap. Geometry, not
		# a billboard: the two ends of the rail still read from any camera.
		geom._disc(1,Vector3(0,.283,0),.048,.018,Y,12)
		geom._turn(11 if installed else 12,Vector3(0,.290,0),
			[[0.,.037],[.008,.044],[.016,.043],[.022,.045],[.038,.040],[.050,.030],[.055,0.]],Y,12)
		var pin:=.038
		for side in [-1.,1.]:
			geom._disc(4,Vector3(side*pin,.218,0),.014,.011,Vector3.RIGHT,8)
	var mesh:=ArrayMesh.new()
	for st in geom.buckets.values():
		st.index()
		st.commit(mesh)
	geom.buckets.clear()
	_barrier_parts[key]=mesh
	return mesh

static func pose_barrier(root:Node3D,progress:float)->void:
	var phase:=smoothstep(0.,1.,clampf(progress,0.,1.))
	# Fixed-size parts slide along the beam; the post and slider maintain
	# their physical dimensions at both contracted and expanded positions.
	var end:=lerpf(.100,.320,phase)
	var slide:=lerpf(.004,.196,phase)
	root.get_node("RedPost").position.z=-end
	root.get_node("YellowPost").position.z=end
	root.get_node("RedSlider").position.z=-slide
	root.get_node("YellowSlider").position.z=slide

static func barrier_fade_materials(rail:Node3D)->Array[Dictionary]:
	var palette:Array[Dictionary]=[]
	for child in rail.get_children():
		var mesh:=child as MeshInstance3D
		if mesh==null:continue
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var source:=mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if source==null:continue
			var copy:=source.duplicate() as StandardMaterial3D
			copy.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mesh.set_surface_override_material(i,copy)
			palette.append({"material":copy,"color":source.albedo_color,"emission":source.emission_energy_multiplier})
	return palette

func _stock(parent: Node3D, kind: String, count: int, factory: Callable, previous: Node3D) -> Node3D:
	var slots: Array = []
	match kind:
		"ore": slots = [Vector2(-.21,-.19),Vector2(-.06,-.17),Vector2(-.253,-.015),
			Vector2(-.104,-.010),Vector2(-.203,.110)]
		"stud": slots = [Vector2(.121,-.15),Vector2(.282,-.141),Vector2(.201,.005)]
		"crystal": slots = [Vector2(.183,.226),Vector2(.034,.252),Vector2(.285,.219)]
	var cap := mini(count,slots.size())
	var dernier := previous
	var growth := minf(1.,maxf(0.,float(count-cap))*0.2)
	for i in cap:
		var item := factory.call(kind) as Node3D if factory.is_valid() else null
		if item == null:
			item = _stud_model() if kind == "stud" else _cargo.carried(kind)
		item.name = "%s%d" % [kind.capitalize(),i+1]
		item.set_meta("construction_material",kind)
		var point: Vector2 = slots[i]
		var size := (.48 if kind=="crystal" else .56 if kind=="ore" else .51)+.08*growth
		item.position = Vector3(point.x,.171 if kind == "stud" else .184,point.y)
		item.scale = Vector3.ONE*size
		item.rotation.y = (-.24+i*.66) if kind != "stud" else ((i+1)%2)*PI*.5
		parent.add_child(item)
		dernier = item
	return dernier

func _stud_model() -> Node3D:
	if _fallback_stud == null:
		geom.buckets.clear()
		geom._h(9,Vector3.ZERO,.248,.085,.164,.018)
		geom._h(8,Vector3(0,-.033,0),.257,.020,.171,.010)
		for x in [-.058,.058]: geom._disc(9,Vector3(x,.058,0),.044,.034,Y,16)
		_fallback_stud = ArrayMesh.new()
		for st in geom.buckets.values():
			st.index()
			st.commit(_fallback_stud)
		geom.buckets.clear()
	var p := MeshInstance3D.new()
	p.mesh = _fallback_stud
	return p

func pad_arrival_floor()->MeshInstance3D:
	if not _effects.has("pad_floor"):
		var plane:=PlaneMesh.new()
		plane.size=Vector2(1.34,1.34)
		_effects["pad_floor"]=plane
	var field:=MeshInstance3D.new()
	field.name="PadArrivalFloor"
	field.mesh=_effects["pad_floor"]
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint:=ShaderMaterial.new()
	paint.shader=PAD_FIELD
	paint.set_shader_parameter("phase",0.)
	field.material_override=paint
	return field

func spark(completion: bool, portal := false) -> MeshInstance3D:
	var key:Variant="portal" if portal else completion
	if not _effects.has(key):
		geom.buckets.clear()
		if portal:
			# The actual modular pad supplies the height of its arrival. Keep
			# the secondary cue close to grade, outside the foot of the slab.
			for i in 4:
				var yaw:=Basis(Y,i*PI*.5)
				var p:=yaw*Vector3(.485,.015,.485)
				geom._h(5,p-yaw*Vector3(.053,0,0),.106,.010,.018,.004,yaw)
				geom._h(5,p-yaw*Vector3(0,0,.053),.018,.010,.106,.004,yaw)
		elif completion:
			for i in 4:
				var yaw := Basis(Y,i*PI*.5)
				var p := yaw*Vector3(.426,.14,.426)
				geom._h(5,p,.074,.015,.025,.006,yaw)
				geom._h(5,p-yaw*Vector3(.023,0,.026),.025,.015,.088,.006,yaw)
				geom._h(6,p+Y*.151,.034,.177,.034,.009,yaw*Basis(Y,.21))
				geom._disc(4,p+Y*.249,.034,.026,Y,12)
		else:
			for i in 6:
				var yaw := Basis(Y,i*TAU/6+.22)
				var p := yaw*Vector3(.091,.030+.030*(i%2),0)
				geom._h(3 if i%2==0 else 4,p,.042,.023,.022,.005,yaw*Basis(Vector3.BACK,.39))
		var batch := ArrayMesh.new()
		for st in geom.buckets.values():
			st.index()
			st.commit(batch)
		geom.buckets.clear()
		_effects[key] = batch
	var fx := MeshInstance3D.new()
	fx.mesh = _effects[key]
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.name = "AssemblyPulse" if completion else "DepositChips"
	return fx

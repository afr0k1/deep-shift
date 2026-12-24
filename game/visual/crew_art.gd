extends RefCounted

# Every rigid assembly is baked once. Independent joints share immutable meshes.
const O = 0xffb816
const T = 0x00898c
const D = 0x103942
const R = 0x192331
const S = 0x91abb7
const W = 0xfff1cb
const G = 0x184764
const L = 0xbefaff
const A = 0xff5421
const F = 0xcafe33
# Separate materials for the cargo's per-facet vertex colours.
const CARGO_STONE := 0x343b3e
const CARGO_GRAIN := 0xac6241
const ClassicEnergyCrystal := preload("res://game/visual/classic_energy_crystal_art.gd")
const CARGO_CLASSIC_KEY := 0x1000000
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var cache = {}
var mats = {}
var batches = {}
var panel = {}

func _mat(c:int):
	if mats.has(c): return mats[c]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color.hex((c << 8) | 255)
	m.roughness = 0.21 if c==G else (0.72 if c==R else 0.42)
	m.metallic = 0.78 if c==S else (0.1 if c==R else 0.36)
	if c in [L,A,F]:
		m.emission_enabled=true
		m.emission=m.albedo_color
		m.emission_energy_multiplier=2.2
	if c in [CARGO_STONE,CARGO_GRAIN]:
		m.albedo_color = Color.WHITE
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = .77 if c == CARGO_STONE else .44
		m.metallic = .59 if c == CARGO_GRAIN else .13
	mats[c]=m
	return m

func _put(mesh:Mesh,c:int,p:Vector3,b=Basis.IDENTITY):
	if not batches.has(c):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[c]=tool
	batches[c].append_from(mesh,0,Transform3D(b,p))

func _bake(parent:Node3D,key:String,p=Vector3.ZERO):
	var node=MeshInstance3D.new()
	node.name=key
	node.position=p
	if not cache.has(key):
		var geo=ArrayMesh.new()
		for c in batches:
			var tool=batches[c]
			tool.set_material(_mat(c))
			tool.commit(geo)
		cache[key]=geo
	node.mesh=cache[key]
	parent.add_child(node)
	batches.clear()
	return node

func _ball(c:int,p:Vector3,size:Vector3):
	var mesh=SphereMesh.new()
	mesh.radial_segments=24
	mesh.rings=14
	_put(mesh,c,p,Basis.from_scale(size))

func _rod(c:int,a:Vector3,b:Vector3,r:float,end=-1.0,n=20):
	var mesh=CylinderMesh.new()
	mesh.bottom_radius=r
	mesh.top_radius=r if end<0 else end
	mesh.height=a.distance_to(b)
	mesh.radial_segments=n
	mesh.rings=0
	_put(mesh,c,(a+b)*0.5,Basis(Quaternion(Y,a.direction_to(b))))

# Sample each face of a rounded signed-distance box. Normals blend at the fillets.
func _box(c:int,p:Vector3,size:Vector3,r=0.009,rot=Vector3.ZERO):
	var key=Vector4(size.x,size.y,size.z,r)
	if not panel.has(key):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h=size*0.5
		var fillet=minf(r,minf(h.x,minf(h.y,h.z))*0.98)
		var core=h-Vector3.ONE*fillet
		var offset=0
		for normal in [X,-X,Y,-Y,Z,-Z]:
			var u=Y if normal.x!=0 else X
			var v=normal.cross(u)
			for i in [-2,-1,1,2]:
				for j in [-2,-1,1,2]:
					var pt=normal*h+sign(i)*u*(h if abs(i)==2 else core)+sign(j)*v*(h if abs(j)==2 else core)
					var near_pt=pt.clamp(-core,core)
					var norm=near_pt.direction_to(pt)
					tool.set_normal(norm)
					tool.add_vertex(near_pt+norm*fillet)
			for i in 3:
				for j in 3:
					for k in [0,1,4,4,1,5]: tool.add_index(offset+i*4+j+k)
			offset+=16
		panel[key]=tool.commit()
	_put(panel[key],c,p,Basis.from_euler(rot))

const CREW_MINER := preload("res://game/visual/crew_renderer_model.gd")

func miner()->Node3D:
	return CREW_MINER.instantiate() as Node3D

func _crawler(s:int):
	var hub=Vector3(s*.342,.143,-.084)
	_box(R,hub,Vector3(.191,.25,.577),.058)
	for i in 4:
		var wheel=hub+Z*(i-.1-1.4)*.186
		_rod(R,wheel-X*s*.095,wheel+X*s*.096,.123)
		_rod(S,wheel+X*s*.096,wheel+X*s*.112,.093)
		_rod(D,wheel+X*s*.112,wheel+X*s*.119,.077)
		_rod(O,wheel+X*s*.119,wheel+X*s*.132,.047,.039,8)
		for j in 5:
			var bolt=wheel+X*s*.119+Y.rotated(X,j*TAU/5)*.059
			_rod(S,bolt,bolt+X*s*.008,.009,-1,6)
	for end in [-1,1]:
		for i in 8:
			var theta=PI*(i+.5)/8
			var pos=hub+Z*.279*end+end*.13*Y.rotated(X,theta)
			_box(R,pos,Vector3(.229,.026,.046),.005,X*theta)
		for i in 11:
			_box(R,hub+Vector3(0,end*.13,(i-5)*.051),Vector3(.229,.026,.046),.004)
	_box(T,hub+Y*.172,Vector3(.238,.061,.783),.025)
	for j in 4:
		_box(O,hub+Vector3(.115*s,.174,.26-j*.043),Vector3(.011,.05,.024),.005,X*.47)
	_box(D,hub+Vector3(0,.19,.336),Vector3(.208,.112,.12),.03)
	for j in [-1,1]:
		var lamp=hub+Vector3(.045*j,.19,.393)
		_rod(S,lamp,lamp+Z*.016,.039)
		_rod(L,lamp+Z*.016,lamp+Z*.022,.028)
	_box(A,hub+Vector3(0,.172,-.394),Vector3(.105,.022,.015))

func _auger():
	# Twin-start spiral cutting flights with carbide teeth.
	_rod(R,Z*.0,Z*.094,.136,.146)
	_rod(O,Z*.04,Z*.072,.151)
	_rod(S,Z*.094,Z*.368,.112,.009,36)
	for side in [0.0,PI]:
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 65:
			var t=i/64.0
			var dir=X.rotated(Z,side+t*TAU*1.35)
			var pos=Z*(.109+t*.258)
			var r=.103*(1-t)+.008
			var depth=.049*(1-t)+.009
			var tip=pos+dir*(r+depth)
			for vertex in [pos+dir*(r-.013)-Z*.016,tip-Z*.009,tip+Z*.009,pos+dir*(r-.013)+Z*.016]:
				tool.add_vertex(vertex)
			if i>0:
				for k in range(3):
					for j in [0,1,4,1,5,4]: tool.add_index((i-1)*4+k+j)
			if i%6==0:
				_rod(S,tip-dir*.013,tip+dir*.016+Z*.009,.019-.01*t,.009-.006*t,6)
		tool.generate_normals()
		_put(tool.commit(),D,Vector3.ZERO)

const SMALL_DIGGER_MODEL := preload("res://game/assets/vehicles/small_digger.glb")
const GRANITE_GRINDER_MODEL := preload("res://game/assets/vehicles/granite_grinder.glb")

func vehicle(kind:String)->Node3D:
	if kind == "small_truck": return _truck()
	if kind == "rapid_rider": return _rapid_rider()
	if kind == "cargo_carrier": return carrier()
	if kind in ["hover_scout","tunnel_scout"]: return _scout(kind)
	if kind == "loader_dozer": return _loader_dozer()
	if kind == "small_digger":
		var digger := SMALL_DIGGER_MODEL.instantiate() as Node3D
		_utility_driver(digger,"Driver",Vector3(0,.189,.147),.77)
		_utility_load(digger,.73,Vector3(0,.164,-.201))
		return digger
	var asset := GRANITE_GRINDER_MODEL if kind == "granite_grinder" else SMALL_DIGGER_MODEL
	var rig := asset.instantiate() as Node3D
	var driver := miner()
	driver.name = "Driver"
	var heavy := kind == "granite_grinder"
	driver.scale = Vector3.ONE * (0.53 if heavy else 0.46)
	driver.position = Vector3(0,0.378 if heavy else 0.35,0.035 if heavy else -0.115)
	for part in ["LegLeft","LegRight","ArmLeft","ArmRight"]:
		var joint := driver.get_node_or_null(part) as Node3D
		if joint != null:
			joint.rotation.x = -1.30 if part.begins_with("Leg") else -0.63
	rig.add_child(driver)
	return rig

# Cargo beds deliberately reserve their port half for warm ore, and their
# starboard half for emeralds, so both remain legible on a mixed delivery.
func _load_surface(kind: int) -> SurfaceTool:
	if not batches.has(kind):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[kind] = surface
	return batches[kind] as SurfaceTool

func _load_face(kind: int, a: Vector3, b: Vector3, c: Vector3, inside: Vector3,
		ca: Color, cb: Color, cc: Color) -> Vector3:
	var t := _load_surface(kind)
	var face := (c-a).cross(b-a).normalized()
	var exterior := face.dot((a+b+c)/3.0-inside) >= 0.0
	t.set_normal(face if exterior else -face)
	t.set_color(ca)
	t.add_vertex(a)
	t.set_color(cb if exterior else cc)
	t.add_vertex(b if exterior else c)
	t.set_color(cc if exterior else cb)
	t.add_vertex(c if exterior else b)
	return face if exterior else -face

func _vein_patch(a: Vector3, b: Vector3, c: Vector3, n: Vector3,
		rng: RandomNumberGenerator, oxide: bool) -> void:
	var center := (a+b+c)/3.0
	var lift := n*.0012
	var p := center.lerp(a, rng.randf_range(.28,.65))+lift
	var q := center.lerp(b, rng.randf_range(.27,.71))+lift
	var r := center.lerp(c, rng.randf_range(.25,.68))+lift
	var hub := center+lift+n*.0018
	var inset := hub-n*.02
	var oxidized := Color("7d3929") if oxide else Color("8c5838")
	var edge := Color("e19758") if oxide else Color("dfab67")
	_load_face(CARGO_GRAIN,p,q,hub,inset,oxidized,edge,Color("d17a46"))
	_load_face(CARGO_GRAIN,q,r,hub,inset,edge,Color("995b35"),Color("612e24"))
	_load_face(CARGO_GRAIN,r,p,hub,inset,oxidized,Color("663e30"),edge)

func _ore_piece(center: Vector3, dims: Vector3, yaw: float, rng: RandomNumberGenerator, oxide: bool) -> void:
	const N := 7
	var rings: Array[PackedVector3Array] = []
	var reference := center + Y*dims.y*.5
	var ink := Color("3c4648") if oxide else Color("4a4741")
	var rim := Color("666b5c") if oxide else Color("766456")
	for j in 4:
		var row := PackedVector3Array()
		for i in N:
			var phase := i*TAU/N+yaw + rng.randf_range(-.12,.12)
			var radius: float = [.54,1.,.88,.52][j]
			radius *= rng.randf_range(.79,1.04)
			var height: float = [.02,.267,.623,.90][j]
			height += rng.randf_range(-.03,.095) if j>0 else 0.0
			row.append(center+Vector3(cos(phase)*dims.x*radius,
				dims.y*height,sin(phase)*dims.z*radius))
		rings.append(row)
	for j in 3:
		for i in N:
			var k := (i+1)%N
			var a := rings[j][i]
			var b := rings[j][k]
			var c := rings[j+1][i]
			var d := rings[j+1][k]
			var shade := ink.lerp(rim,rng.randf_range(.05,.70)*j/2.0)
			var n := _load_face(CARGO_STONE,a,b,c,reference,shade,shade,shade)
			_load_face(CARGO_STONE,b,d,c,reference,shade.darkened(.11),shade.darkened(.11),shade.darkened(.11))
			if j>=1 and (i+j)%3 == 0:
				_vein_patch(a,b,c,n,rng,oxide)
	var crown := center + Vector3(dims.x*.12,dims.y*.996,-dims.z*.15)
	for i in N:
		var k := (i+1)%N
		var shade := rim.lerp(ink,rng.randf_range(0.06,.55))
		var n := _load_face(CARGO_STONE,rings[3][i],rings[3][k],crown,reference,shade,shade,shade)
		if i%2 == 0:
			_vein_patch(rings[3][i],rings[3][k],crown,n,rng,oxide)
	for i in N:
		_load_face(CARGO_STONE,rings[0][i],rings[0][(i+1)%N],center,reference,ink,ink,ink)

func _truck_ore() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13193
	_ore_piece(Vector3(-.111,.404,-.413),Vector3(.059,.137,.060),.21,rng,false)
	_ore_piece(Vector3(-.036,.404,-.369),Vector3(.051,.092,.047),.43,rng,true)
	_ore_piece(Vector3(-.127,.405,-.288),Vector3(.049,.084,.066),.18,rng,true)
	_ore_piece(Vector3(-.047,.405,-.239),Vector3(.062,.111,.068),.58,rng,false)
	_ore_piece(Vector3(-.148,.406,-.165),Vector3(.035,.067,.042),.52,rng,false)
	_ore_piece(Vector3(-.088,.411,-.131),Vector3(.046,.068,.052),.37,rng,true)
	_ore_piece(Vector3(-.052,.409,-.449),Vector3(.016,.039,.025),.30,rng,true)
	_ore_piece(Vector3(-.170,.407,-.339),Vector3(.021,.028,.026),.68,rng,false)

func _truck_crystal() -> void:
	var finishes := ClassicEnergyCrystal.materials()
	var surfaces: Array[SurfaceTool] = []
	for i in finishes.size():
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces.append(surface)
	ClassicEnergyCrystal.append_cluster(surfaces,Vector3(.108,.410,-.397),.046,.204,
		Basis(Y,.20))
	ClassicEnergyCrystal.append_cluster(surfaces,Vector3(.148,.410,-.248),.045,.174,
		Basis(Y,.76))
	ClassicEnergyCrystal.append_cluster(surfaces,Vector3(.106,.410,-.117),.038,.152,
		Basis(Y,1.33))
	for i in surfaces.size():
		var points = surfaces[i].commit_to_arrays()[Mesh.ARRAY_VERTEX]
		if points != null and not points.is_empty():
			var key := CARGO_CLASSIC_KEY+i
			mats[key] = finishes[i]
			batches[key] = surfaces[i]

const SMALL_TRUCK_MODEL := preload("res://game/assets/vehicles/small_truck.glb")
const CARRIER_MODEL := preload("res://game/assets/vehicles/cargo_carrier.glb")
const RAPID_RIDER_MODEL := preload("res://game/assets/vehicles/rapid_rider.glb")
const SCOUT_MODEL := preload("res://game/assets/vehicles/hover_scout.glb")
const TUNNEL_MODEL := preload("res://game/assets/vehicles/tunnel_scout.glb")
const DOZER_MODEL := preload("res://game/assets/vehicles/loader_dozer.glb")

func _utility_load(node: Node3D, size: float, shift: Vector3):
	if not cache.has("TruckMixed"):
		_truck_ore()
		_truck_crystal()
	var mixed = _bake(node,"TruckMixed")
	mixed.name = "Cargo"
	if not cache.has("OreLoad"): _truck_ore()
	var ore = _bake(node,"OreLoad")
	if not cache.has("CrystalLoad"): _truck_crystal()
	var crystal = _bake(node,"CrystalLoad")
	for cargo in [mixed,ore,crystal]:
		cargo.scale = Vector3.ONE * size
		cargo.position = shift
		cargo.hide()

func _utility_driver(rig: Node3D, name_: String, at: Vector3, size: float) -> Node3D:
	var driver := miner()
	driver.name = name_
	driver.position = at
	driver.scale = Vector3.ONE * size
	for part in ["LegLeft","LegRight","ArmLeft","ArmRight"]:
		var joint := driver.get_node_or_null(part) as Node3D
		if joint != null:
			joint.rotation.x = -1.30 if part.begins_with("Leg") else -0.65
	rig.add_child(driver)
	return driver

func _truck()->Node3D:
	var node := SMALL_TRUCK_MODEL.instantiate() as Node3D
	_utility_driver(node,"Driver",Vector3(0,.196,.139),.78)
	_utility_load(node,.92,Vector3(0,.088,-.13))
	return node

func _scout(kind: String) -> Node3D:
	var model := TUNNEL_MODEL if kind == "tunnel_scout" else SCOUT_MODEL
	var node := model.instantiate() as Node3D
	var seat := node.find_child("Seat",true,false) as Node3D
	var at := seat.position if seat != null else Vector3(0,.31,-.039)
	_utility_driver(node,"Driver",at,.62)
	return node

func _loader_dozer() -> Node3D:
	var node := DOZER_MODEL.instantiate() as Node3D
	var seat := node.find_child("Seat",true,false) as Node3D
	_utility_driver(node,"Driver",seat.position if seat != null else Vector3(0,.651,-.081),.58)
	return node

func carrier(with_sailor: bool = true) -> Node3D:
	var node := CARRIER_MODEL.instantiate() as Node3D
	if with_sailor:
		var seat := node.find_child("Seat",true,false) as Node3D
		if seat != null:
			_utility_driver(seat,"Driver",Vector3(0,-.135,0),.61)
	return node

func _rapid_rider()->Node3D:
	var node := RAPID_RIDER_MODEL.instantiate() as Node3D
	_utility_driver(node,"Driver",Vector3(0,.155,.085),.515)
	_utility_load(node,.75,Vector3(0,-.139,-.04))
	var passenger := _utility_driver(node,"Passenger",Vector3(0,.185,-.29),.48)
	passenger.hide()
	return node

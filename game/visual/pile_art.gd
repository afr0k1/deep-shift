extends RefCounted
## Mineral batches shared across seeded piles, held specimens and truck slots.

const MATRIX := preload("res://game/visual/mineral_matrix.gdshader")
const ClassicCrystal := preload("res://game/visual/classic_energy_crystal_art.gd")
var stash: Dictionary = {}
var metals: Array[Material] = []
var glass: Array[Material] = []

func _paint() -> void:
	for tone in ["504a40","605648","796550","565556"]:
		var stone := ShaderMaterial.new()
		stone.shader = MATRIX
		stone.set_shader_parameter("matrix_tone",Color(tone))
		stone.set_shader_parameter("inclusion_tone",Color("de9b59"))
		metals.append(stone)
	for tone in ["9a5833","c48b51","cfb88f"]:
		var plate := StandardMaterial3D.new()
		plate.albedo_color = Color(tone)
		plate.roughness = .42
		plate.metallic = .72
		metals.append(plate)
	glass = ClassicCrystal.materials()

func _surfaces(materials: Array[Material]) -> Array[SurfaceTool]:
	var out: Array[SurfaceTool] = []
	for material in materials:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_material(material)
		out.append(s)
	return out

func _emit(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,normal: Vector3) -> void:
	var clockwise := (c-a).cross(b-a).dot(normal) > 0.0
	for point in [a,b if clockwise else c,c if clockwise else b]:
		s.set_normal(normal)
		s.add_vertex(point)

func _face(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,inside: Vector3) -> Vector3:
	var normal := (c-a).cross(b-a).normalized()
	if normal.dot((a+b+c)/3.0-inside) < 0.0:
		normal = -normal
	_emit(s,a,b,c,normal)
	return normal

func _flakes(s: Array[SurfaceTool],rng: RandomNumberGenerator,a: Vector3,b: Vector3,c: Vector3,n: Vector3) -> void:
	# Several exposed plates follow a broken mineral ribbon. Keep all barycentric
	# points inside the rock face and offset slightly to avoid z-fighting.
	for j in 3:
		var x := .14 + j*.19 + rng.randf_range(-.04,.04)
		var y := .23 - j*.042 + rng.randf_range(-.025,.04)
		var w := rng.randf_range(.077,.16)
		var h := rng.randf_range(.045,.100)
		var pts: Array[Vector3] = []
		for v in [Vector2(x-w*.6,y),Vector2(x-w*.3,y+h*.54),Vector2(x+w*.45,y+h*.32),
				Vector2(x+w*.58,y-h*.39),Vector2(x-w*.13,y-h*.56)]:
			pts.append(a+(b-a)*v.x+(c-a)*v.y+n*.0018)
		var center := (pts[0]+pts[1]+pts[2]+pts[3]+pts[4])*.2+n*.0015
		for i in pts.size():
			_emit(s[4+posmod(i+j,3)],center,pts[i],pts[(i+1)%pts.size()],n)

func _rock(s: Array[SurfaceTool],rng: RandomNumberGenerator,p: Vector3,r: float,h: float,rich: bool) -> void:
	var corners := 8 if rich else 6
	var basis := Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.RIGHT,rng.randf_range(-.32,.32))
	var rings: Array[PackedVector3Array] = []
	var ramps := [.68,.96,.91,.59]
	var heights := [0.0,.22,.61,.90]
	var angles: Array[float] = []
	for i in corners:
		angles.append(TAU*i/corners + rng.randf_range(-.16,.16))
	for j in 4:
		var row := PackedVector3Array()
		for i in corners:
			var radius: float = r*ramps[j]*rng.randf_range(.82,1.15)
			var a := angles[i]+j*.053
			row.append(p+basis*Vector3(cos(a)*radius+j*r*.035,h*(heights[j]+rng.randf_range(-.065,.065)),sin(a)*radius))
		rings.append(row)
	var inside := p+basis*Vector3(0,h*.45,0)
	var crown := p+basis*Vector3(r*.14,h*.99,-r*.10)
	for i in corners:
		var next := (i+1)%corners
		var shade := rng.randi_range(0,3)
		for j in 3:
			var a := rings[j][i]
			var b := rings[j][next]
			var c := rings[j+1][i]
			var d := rings[j+1][next]
			var n := _face(s[shade],a,b,c,inside)
			_face(s[(shade+int(j==2))%4],b,d,c,inside)
			if rich and ((i+j*2)%4 == 0 or (i+j*3)%11 == 0):
				_flakes(s,rng,a,b,c,n)
		_face(s[shade],rings[3][i],rings[3][next],crown,inside)
		_face(s[0],rings[0][i],rings[0][next],p,inside)

func _bake(mesh: ArrayMesh,surfaces: Array[SurfaceTool],count: int) -> void:
	if count <= 0:
		return
	for surface in surfaces:
		var data := surface.commit_to_arrays()
		if data[Mesh.ARRAY_VERTEX] != null and not data[Mesh.ARRAY_VERTEX].is_empty():
			surface.commit(mesh)

func carried(kind: String) -> MeshInstance3D:
	if metals.is_empty(): _paint()
	var crystalline := kind == "crystal"
	var key := "CarriedCrystal" if crystalline else "CarriedOre"
	if not stash.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 159871 if crystalline else 109253
		var surfaces := _surfaces(glass if crystalline else metals)
		if crystalline:
			ClassicCrystal.append_cluster(surfaces,Vector3(0,-.116*ClassicCrystal.SIZE_FACTOR,0),.103,.232,Basis(Vector3.UP,.27))
		else:
			_rock(surfaces,rng,Vector3(0,-.084,0),.126,.165,true)
		var merged := ArrayMesh.new()
		_bake(merged,surfaces,1)
		stash[key] = merged
	var model := MeshInstance3D.new()
	model.name = "EnergyCrystal" if crystalline else "OreChunk"
	model.mesh = stash[key]
	return model

func pile(ore: int,crystal: int,seed_value: int) -> Node3D:
	if metals.is_empty(): _paint()
	var na := clampi(ore,0,8)
	var nb := clampi(crystal,0,7)
	var key := Vector3i(na,nb,posmod(seed_value,11))
	if not stash.has(key):
		var mesh := ArrayMesh.new()
		# Two neighbouring, seeded scatter lobes. Never use the current stock to
		# lay them out: a miner lifting ore must not rearrange nearby crystals.
		var bearing := key.z * 2.39996323
		for q in 2:
			var s := _surfaces(metals if q==0 else glass)
			var n := na if q==0 else nb
			var shift := (.134 if q==0 else -.134)
			for i in n:
				var rng := RandomNumberGenerator.new()
				rng.seed = 1118831 + key.z*379 + q*7919 + i*139
				var a := i*2.39996323+rng.randf_range(-.20,.20)+q*.51
				var d := sqrt(float(i))*.070
				var p := Vector3(sin(a)*d+shift,.029,cos(a)*d).rotated(Vector3.UP,bearing)
				var radius := rng.randf_range(.058,.107)*(1.27 if i==0 else 1.0)
				var h := radius*rng.randf_range(1.0,1.8) if q==0 else radius*rng.randf_range(1.9,2.77)
				var rim := Vector3(cos(a+.83+q*.65),0,sin(a+.83+q*.65))
				if q == 0:
					_rock(s,rng,p,radius,h,true)
					if i < 4: _rock(s,rng,p+rim*radius*1.05,radius*.35,h*.32,false)
				else:
					ClassicCrystal.append_cluster(s,p,radius*1.04,h,Basis(Vector3.UP,rng.randf_range(0,TAU)))
			_bake(mesh,s,n)
		stash[key] = mesh
	var node := MeshInstance3D.new()
	node.name = "LooseResources"
	node.mesh = stash[key]
	return node

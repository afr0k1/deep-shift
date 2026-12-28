extends RefCounted
## Molded handheld quarry tools, fitted to the crew's molded C-grip.

const OCHRE := Color("fbba3e")
const TEAL := Color("247f81")
const RUBBER := Color("25313c")
const STEEL := Color("a6bdc3")
const EDGE := Color("d7e5df")
const LIGHT := Color("d6faef")
const HOLD := Vector3(0,0,.019)
const DRILL_GRIP_HALF := .154
const DRILL_TIP := Vector3(0,.045,.331)
const NAMES := {"drill":"DrillTool","shovel":"ShovelTool","hammer":"HammerTool","freezer":"FreezerTool","pusher":"PusherTool","light_guard":"LightGuardTool"}
var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var _surfaces: Dictionary = {}

func tool(kind: String) -> MeshInstance3D:
	if not NAMES.has(kind):
		return null
	if not _meshes.has(kind):
		match kind:
			"drill": _drill()
			"shovel": _shovel()
			"hammer": _hammer()
			"freezer": _freezer()
			"pusher": _pusher()
			"light_guard": _light_guard()
		var geometry := ArrayMesh.new()
		for c in _surfaces:
			var surface := _surfaces[c] as SurfaceTool
			surface.set_material(_material(c))
			surface.commit(geometry)
		_surfaces.clear()
		_meshes[kind] = geometry
		if kind == "drill":
			_drill_striker()
			var striker := ArrayMesh.new()
			for c in _surfaces:
				var surface := _surfaces[c] as SurfaceTool
				surface.set_material(_material(c))
				surface.commit(striker)
			_surfaces.clear()
			_meshes["drill_striker"] = striker
	var node := MeshInstance3D.new()
	node.name = NAMES[kind]
	node.mesh = _meshes[kind]
	node.position = HOLD
	match kind:
		"drill":
			node.rotation_degrees = Vector3(-8,-8,0)
			node.position = HOLD - node.basis * Vector3(DRILL_GRIP_HALF,0,0)
			var striker := MeshInstance3D.new()
			striker.name = "Striker"
			striker.mesh = _meshes["drill_striker"]
			node.add_child(striker)
		"shovel": node.rotation_degrees = Vector3(-26,-13,-13)
		"hammer": node.rotation_degrees = Vector3(27,-11,-19)
		"freezer", "pusher": node.rotation_degrees = Vector3(12,-16,-11)
		"light_guard": node.rotation_degrees = Vector3(0,0,0)
	return node

func _material(c: Color) -> StandardMaterial3D:
	if not _materials.has(c):
		var finish := StandardMaterial3D.new()
		finish.albedo_color = c
		finish.roughness = .67 if c == RUBBER else .38
		finish.metallic = .61 if c == STEEL or c == EDGE else .06
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		if c == LIGHT:
			finish.emission_enabled = true
			finish.emission = c
			finish.emission_energy_multiplier = .38
		_materials[c] = finish
	return _materials[c] as StandardMaterial3D

func _mesh(c: Color) -> SurfaceTool:
	if not _surfaces.has(c):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[c] = surface
	return _surfaces[c] as SurfaceTool

func _rod(c: Color, start: Vector3, end: Vector3, radius: float, top := -1.0, sides := 16) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top < 0 else top
	shape.height = start.distance_to(end)
	shape.radial_segments = sides
	var q := Quaternion(Vector3.UP,start.direction_to(end))
	_mesh(c).append_from(shape,0,Transform3D(Basis(q),start.lerp(end,.5)))

func _panel(c: Color, center: Vector3, dimensions: Vector3, angle := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = dimensions
	_mesh(c).append_from(shape,0,Transform3D(Basis.from_euler(angle),center))

func _triangle(c: Color, a: Vector3, b: Vector3, d: Vector3) -> void:
	var surface := _mesh(c)
	var normal := (d-a).cross(b-a).normalized()
	surface.set_normal(normal)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(d)

func _quad(c: Color, a: Vector3, b: Vector3, d: Vector3, e: Vector3) -> void:
	_triangle(c,a,b,d)
	_triangle(c,a,d,e)

func _drill() -> void:
	# The PC Landslide film shows a broad moulded rectangular pneumatic tool
	# supported by both hands, not a light pistol-shaped rotary power drill.
	# Both C-grip centres are at +/-DRILL_GRIP_HALF in tool space.
	_rod(STEEL,Vector3(-.174,0,0),Vector3(.174,0,0),.014, .014,18)
	for side in [-1,1]:
		var x := float(side)*DRILL_GRIP_HALF
		_rod(RUBBER,Vector3(x-.023,0,0),Vector3(x+.023,0,0),.022,.022,18)
		for ridge in [-1,1]:
			_rod(TEAL,Vector3(x+ridge*.020,0,0),Vector3(x+ridge*.024,0,0),.024,.024,18)
		_rod(STEEL,Vector3(side*.096,0,0),Vector3(side*.066,.041,.013),.018,.017,16)
	# Deep dark ribbed motor housing with machined silver end caps and a
	# small ochre safety collar. The flat panels read at normal top camera.
	_panel(RUBBER,Vector3(0,.045,.064),Vector3(.145,.118,.174))
	_panel(STEEL,Vector3(0,.045,-.025),Vector3(.151,.123,.025))
	_panel(STEEL,Vector3(0,.045,.151),Vector3(.149,.120,.025))
	for side in [-1,1]:
		_panel(TEAL,Vector3(side*.074,.058,.062),Vector3(.022,.082,.141))
		for i in 4:
			_panel(STEEL,Vector3(side*.086,.060,.005+i*.036),Vector3(.009,.058,.011))
		_panel(RUBBER,Vector3(side*.066,.007,.062),Vector3(.011,.026,.13))
	for j in 4:
		_panel(STEEL,Vector3(0,.108,.004+j*.036),Vector3(.115,.012,.008))
	var axis := Vector3(0,.045,0)
	_rod(RUBBER,axis+Vector3.BACK*.157,axis+Vector3.BACK*.185,.056,.046,16)
	_rod(OCHRE,axis+Vector3.BACK*.181,axis+Vector3.BACK*.199,.047,.045,18)
	_rod(STEEL,axis+Vector3.BACK*.198,axis+Vector3.BACK*.226,.044,.031,18)
	_rod(RUBBER,axis+Vector3.BACK*.219,axis+Vector3.BACK*.233,.032,.030,18)

func _drill_striker() -> void:
	# Sliding pneumatic bit, rather than a static helix on the housing.
	var axis := Vector3(0,.045,0)
	_rod(STEEL,axis+Vector3.BACK*.210,axis+Vector3.BACK*.286,.026,.021,18)
	_rod(EDGE,axis+Vector3.BACK*.275,axis+Vector3.BACK*.316,.022,.010,12)
	_rod(STEEL,axis+Vector3.BACK*.315,axis+Vector3.BACK*.331,.010,.001,8)
	for s in [-1,1]:
		_panel(STEEL,axis+Vector3(s*.020,0,.271),Vector3(.009,.025,.054))

func _shovel() -> void:
	_rod(STEEL,Vector3(0,-.124,0),Vector3(0,.097,0),.0105)
	_rod(RUBBER,Vector3(0,-.033,0),Vector3(0,.032,0),.015)
	_rod(OCHRE,Vector3(0,.085,0),Vector3(0,.124,0),.014)
	# Rounded D grip, enough opening to remain recognizable in profile.
	var grip := [Vector2(-.030,.128),Vector2(-.042,.149),Vector2(-.035,.172),
		Vector2(.035,.172),Vector2(.042,.149),Vector2(.030,.128),Vector2(-.030,.128)]
	for i in grip.size()-1:
		var a: Vector2 = grip[i]
		var b: Vector2 = grip[i+1]
		_rod(OCHRE,Vector3(a.x,a.y,0),Vector3(b.x,b.y,0),.008)
	_rod(RUBBER,Vector3(-.024,.173,0),Vector3(.024,.173,0),.009)
	# Pressed blade, shallow curved sidewall and sharpened leading lip.
	var rows := [
		Vector3(.022,-.108,.008),Vector3(.057,-.132,.008),
		Vector3(.064,-.190,.015),Vector3(.054,-.218,.023),
		Vector3(.035,-.229,.028)
	]
	for j in rows.size()-1:
		var a: Vector3 = rows[j]
		var b: Vector3 = rows[j+1]
		for s in [-1,1]:
			var left := Vector3(0,a.y,a.z-.014)
			var right := Vector3(s*a.x,a.y,a.z+.008)
			var bottom_right := Vector3(s*b.x,b.y,b.z+.008)
			var bottom_left := Vector3(0,b.y,b.z-.014)
			_quad(TEAL if j<2 else STEEL,left,right,bottom_right,bottom_left)
			_quad(EDGE,right,right+Vector3.UP*.004+Vector3.BACK*.004,
				bottom_right+Vector3.UP*.004+Vector3.BACK*.004,bottom_right)
	var low: Vector3 = rows.back()
	_rod(EDGE,Vector3(-low.x,low.y,low.z+.005),Vector3(low.x,low.y,low.z+.005),.006)
	_rod(OCHRE,Vector3(0,-.130,.009),Vector3(0,-.095,.008),.0165)

func _hammer() -> void:
	_rod(RUBBER,Vector3(0,-.089,0),Vector3(0,.062,0),.016)
	_rod(OCHRE,Vector3(0,-.091,0),Vector3(0,-.072,0),.020)
	_rod(OCHRE,Vector3(0,.046,0),Vector3(0,.129,0),.014)
	_rod(TEAL,Vector3(0,.104,0),Vector3(0,.143,0),.027)
	var crown := Vector3(0,.139,.009)
	_rod(STEEL,crown-Vector3.RIGHT*.075,crown+Vector3.RIGHT*.075,.040,.032,8)
	_rod(EDGE,crown-Vector3.RIGHT*.089,crown-Vector3.RIGHT*.060,.036,.042,8)
	_rod(EDGE,crown+Vector3.RIGHT*.067,crown+Vector3.RIGHT*.087,.036,.031,8)
	_panel(RUBBER,crown+Vector3.UP*.036,Vector3(.062,.011,.036))
	_panel(TEAL,crown+Vector3.BACK*.035,Vector3(.060,.021,.009))


func _freezer() -> void:
	# Handheld fantasy emblem: icy stone above a compact molded block,
	# with no barrel, sight, magazine or real electronics.
	var ice := Color("78cee5")
	var shadow_ice := Color("448db5")
	_rod(RUBBER,Vector3(0,-.061,0),Vector3(0,.075,0),.017)
	_rod(TEAL,Vector3(0,-.069,0),Vector3(0,-.047,0),.022,.018,10)
	_rod(TEAL,Vector3(0,.049,0),Vector3(0,.087,0),.027,.034,12)
	_panel(TEAL,Vector3(0,.091,.008),Vector3(.108,.083,.086),Vector3(0,.12,0))
	_panel(ice,Vector3(0,.126,.008),Vector3(.103,.020,.083),Vector3(0,.12,0))
	_panel(RUBBER,Vector3(0,.088,.054),Vector3(.077,.059,.014))
	var face := Vector3(0,.089,.065)
	for i in 3:
		var ray := Vector3.RIGHT.rotated(Vector3.BACK,i*PI/3)*.022
		_rod(LIGHT,face-ray,face+ray,.0035,-1,6)
	_rod(LIGHT,face-Vector3.BACK*.005,face+Vector3.BACK*.005,.008,-1,8)
	_rod(TEAL,Vector3(0,.135,.009),Vector3(0,.155,.009),.043,.038,12)
	var middle := Vector3(.001,.182,.008)
	var tip := Vector3(.014,.244,-.006)
	var heel := Vector3(-.003,.145,.007)
	for i in 6:
		var u := i*TAU/6+.18
		var v := (i+1)*TAU/6+.18
		var a := middle+Vector3(cos(u)*.035,.004*sin(2.0*u),sin(u)*.031)
		var b := middle+Vector3(cos(v)*.035,.004*sin(2.0*v),sin(v)*.031)
		_triangle([ice,LIGHT,shadow_ice][i%3],a,b,tip)
		_triangle([shadow_ice,ice,LIGHT][i%3],heel,b,a)


func _pusher()->void:
	# Handheld amber crystal resonator, deliberately a toy silhouette.
	var amber:=Color("ffb64f")
	_rod(RUBBER,Vector3(0,-.061,0),Vector3(0,.086,0),.019)
	_panel(TEAL,Vector3(0,.098,0),Vector3(.105,.092,.084))
	_panel(amber,Vector3(0,.122,.040),Vector3(.079,.075,.022),Vector3(0,.04,0))
	_rod(TEAL,Vector3(0,.139,.009),Vector3(0,.164,.009),.043,.038,12)
	_rod(amber,Vector3(0,.160,.009),Vector3(.014,.244,-.006),.034,.003,6)

# An abstract violet light-token: a toy-like visual marker rather than
# a depiction of real hardware. The simulation owns its one-use state.
func _light_guard() -> void:
	_panel(TEAL,Vector3(0,.03,0),Vector3(.09,.10,.09))
	_panel(Color("#b980fa"),Vector3(0,.125,0),Vector3(.14,.14,.14),Vector3(0,0,PI/4))
	_panel(LIGHT,Vector3(0,.125,0),Vector3(.05,.18,.05))

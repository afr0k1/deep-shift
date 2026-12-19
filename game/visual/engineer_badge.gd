extends RefCounted
## Compact qualification insignia, independent of crew GLB and job logic.

const MARK_HEIGHT := 0.838
const SPANNER := [
	Vector2(-.105,-.48), Vector2(.105,-.48), Vector2(.137,-.40),
	Vector2(.103,.116), Vector2(.258,.206), Vector2(.305,.362),
	Vector2(.237,.48), Vector2(.139,.399), Vector2(.124,.275),
	Vector2(0,.222), Vector2(-.124,.275), Vector2(-.139,.399),
	Vector2(-.237,.48), Vector2(-.305,.362), Vector2(-.258,.206),
	Vector2(-.103,.116), Vector2(-.137,-.40)
]
const ANCHOR := [
	Vector2(-.084,.34), Vector2(.084,.34), Vector2(.084,.18),
	Vector2(.29,.18), Vector2(.29,.063), Vector2(.084,.063),
	Vector2(.084,-.32), Vector2(.25,-.27), Vector2(.37,-.125),
	Vector2(.225,-.10), Vector2(.405,.02), Vector2(.51,-.157),
	Vector2(.407,-.148), Vector2(.366,-.285), Vector2(.218,-.405),
	Vector2(0,-.477), Vector2(-.218,-.405), Vector2(-.366,-.285),
	Vector2(-.407,-.148), Vector2(-.51,-.157), Vector2(-.405,.02),
	Vector2(-.225,-.10), Vector2(-.37,-.125), Vector2(-.25,-.27),
	Vector2(-.084,-.32), Vector2(-.084,.063), Vector2(-.29,.063),
	Vector2(-.29,.18), Vector2(-.084,.18),
]
const FRAME := [
	Vector2(-.085,-.067), Vector2(.072,-.067), Vector2(.107,-.034),
	Vector2(.107,.050), Vector2(.076,.079), Vector2(-.073,.079),
	Vector2(-.107,.046), Vector2(-.107,-.034)
]
const PALETTES := [
	[Color("d9a03c"), Color("352619"), Color("ffdc86")],
	[Color("46b2ac"), Color("163630"), Color("a5f4e3")],
	[Color("7d96ea"), Color("1d294f"), Color("c6d6ff")],
	[Color("bc7fec"), Color("302049"), Color("f6dcff")],
	[Color("5bbbea"), Color("183147"), Color("dbfaff")],
]
var _badge_mesh: ArrayMesh
var _row_meshes: Dictionary = {}
var _badge_finish: StandardMaterial3D
var _tool_mesh: ArrayMesh

func badge() -> Node3D:
	if _badge_mesh == null:
		_badge_mesh = _make_badge()
	var insignia := MeshInstance3D.new()
	insignia.name = "EngineerBadge"
	insignia.position = Vector3(0, MARK_HEIGHT, 0)
	insignia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	insignia.mesh = _badge_mesh
	return insignia

## A single billboard keeps all visible marks horizontally aligned at every
## miner/camera yaw, including when qualifications change while off-screen.
func qualification_badge() -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.name = "QualificationBadge"
	mark.position.y = MARK_HEIGHT
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.hide()
	return mark

func set_roles(mark: MeshInstance3D, engineer: bool, driver: bool, sailor: bool, geologist := false, pilot := false) -> void:
	var mask := (1 if engineer else 0) | (2 if driver else 0) | (4 if sailor else 0) | (8 if geologist else 0) | (16 if pilot else 0)
	if mask != 0 and not _row_meshes.has(mask):
		var roles: Array[int] = []
		for role in PALETTES.size():
			if mask & (1 << role):
				roles.append(role)
		_row_meshes[mask] = _make_row(roles)
	var desired := _row_meshes.get(mask) as ArrayMesh
	if mark.mesh != desired:
		mark.mesh = desired
	mark.visible = mask != 0

func _polygon(tool: SurfaceTool, points: PackedVector2Array, z: float, color: Color, back := false) -> void:
	var triangles := Geometry2D.triangulate_polygon(points)
	# Geometry2D yields counter-clockwise triangles; Godot 3D surfaces are clockwise.
	if not back: triangles.reverse()
	tool.set_color(color)
	tool.set_normal(Vector3.FORWARD if back else Vector3.BACK)
	for index in triangles:
		var v := points[index]
		tool.add_vertex(Vector3(v.x,v.y,z))

func _silhouette(tool: SurfaceTool, points: Array, origin: Vector2, factor: float,
		angle: float, z: float, color: Color) -> void:
	var shape := PackedVector2Array()
	for v in points:
		shape.append(origin + Vector2(v).rotated(angle)*factor)
	_polygon(tool,shape,z,color)

func _ring(tool: SurfaceTool, center: Vector2, inner: float, outer: float, z: float,
		color: Color, corners: int) -> void:
	for i in corners:
		var a := Vector2.from_angle(TAU*i/corners)
		var b := Vector2.from_angle(TAU*(i+1)/corners)
		_polygon(tool,PackedVector2Array([center+a*inner,center+a*outer,
			center+b*outer,center+b*inner]),z,color)

func _wheel(tool: SurfaceTool, p: Vector2, size: float, color: Color) -> void:
	_ring(tool,p,.033*size,.050*size,.002,color,16)
	var spoke := [Vector2(-.065,.024), Vector2(.065,.024),
			Vector2(.090,.340), Vector2(-.090,.340)]
	for i in 3:
		_silhouette(tool,spoke,p,.123*size,(i+.5)*TAU/3.0,.003,color)
	var hub := PackedVector2Array()
	for i in 8:
		hub.append(p + Vector2.from_angle(TAU*i/8.0)*.014*size)
	_polygon(tool,hub,.0035,color)

func _make_badge() -> ArrayMesh:
	return _make_row([0])

func _make_row(roles: Array[int]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := 1.0 if roles.size() == 1 else .82
	for index in roles.size():
		var role := roles[index]
		var offset := Vector2((index-(roles.size()-1)*.5)*.198,0)
		var colors: Array = PALETTES[role]
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for p in FRAME:
			outer.append(offset + p*size)
			inner.append(offset + p*size*Vector2(.87,.83))
		_polygon(tool,outer,0.0,colors[0])
		_polygon(tool,inner,.001,colors[1])
		match role:
			0:
				_silhouette(tool,SPANNER,offset + Vector2(0,.006)*size,.126*size,-.76,.002,colors[2])
			1:
				_wheel(tool,offset + Vector2(0,.006)*size,size,colors[2])
			2:
				_silhouette(tool,ANCHOR,offset + Vector2(0,.006)*size,.104*size,0.0,.002,colors[2])
				_ring(tool,offset + Vector2(0,.049)*size,.009*size,.016*size,.003,colors[2],12)
			3:
				_silhouette(tool,[Vector2(-.34,-.16),Vector2(-.37,.11),Vector2(0,.51),
					Vector2(.37,.11),Vector2(.34,-.16),Vector2(0,-.50)],offset,.113*size,0.0,.002,colors[2])
				_silhouette(tool,[Vector2(-.088,-.37),Vector2(-.04,.34),Vector2(.14,.08),
					Vector2(.11,-.14)],offset,.113*size,0.0,.003,colors[1])
			4:
				_silhouette(tool,[Vector2(-.49,.02),Vector2(-.09,-.10),Vector2(0,.35),
					Vector2(.09,-.10),Vector2(.49,.02),Vector2(.48,-.17),Vector2(.10,-.27),
					Vector2(0,-.43),Vector2(-.10,-.27),Vector2(-.48,-.17)],offset,.131*size,0.0,.002,colors[2])
	if _badge_finish == null:
		_badge_finish = StandardMaterial3D.new()
		_badge_finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_badge_finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		_badge_finish.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_badge_finish.vertex_color_use_as_albedo = true
	tool.set_material(_badge_finish)
	return tool.commit()

## Optional prop: parent to Suit/ArmRight/GripRight and toggle during repair.
## Its narrow shaft fits the molded hand opening without touching the faces.
func repair_tool() -> Node3D:
	if _tool_mesh == null:
		_tool_mesh = _make_spanner()
	var spanner := MeshInstance3D.new()
	spanner.name = "RepairSpanner"
	spanner.mesh = _tool_mesh
	spanner.position = Vector3(0.0,-.006,.038)
	spanner.rotation_degrees = Vector3(77.0,0.0,-12.0)
	return spanner

func _make_spanner() -> ArrayMesh:
	var outline := PackedVector2Array()
	for p in SPANNER:
		outline.append(Vector2(p)*.200 + Vector2(0,.047))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const HALF_DEPTH := .008
	var silver := Color("a6b0bd")
	_polygon(tool,outline,HALF_DEPTH,silver)
	_polygon(tool,outline,-HALF_DEPTH,silver.darkened(.17),true)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		tool.set_color(silver.darkened(.24))
		tool.set_normal(Vector3(b.y-a.y,a.x-b.x,0).normalized())
		for q in [Vector3(a.x,a.y,-HALF_DEPTH), Vector3(b.x,b.y,-HALF_DEPTH), Vector3(b.x,b.y,HALF_DEPTH),
				Vector3(a.x,a.y,-HALF_DEPTH), Vector3(b.x,b.y,HALF_DEPTH), Vector3(a.x,a.y,HALF_DEPTH)]:
			tool.add_vertex(q)
	var steel := StandardMaterial3D.new()
	steel.metallic = .58
	steel.roughness = .36
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	steel.vertex_color_use_as_albedo = true
	tool.set_material(steel)
	return tool.commit()

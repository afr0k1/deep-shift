extends RefCounted
## Recognizable PC-style energy crystal: five square columns on an octagonal heel.

const SIZE_FACTOR := .75
const LIVE := ["468618", "70b629", "96d33a", "bbe75a", "d3f27a"]
const SPENT := ["59308a", "8245ac", "a35ec6", "bd82dc", "d59cee"]

static func materials(depleted: bool = false) -> Array[Material]:
	var out: Array[Material] = []
	for tone: String in SPENT if depleted else LIVE:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tone)
		mat.roughness = .40
		mat.metallic = .04
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = .27 if depleted else .42
		out.append(mat)
	return out

static func _tri(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, inner: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	var correct := normal.dot((a+b+c)/3.0-inner) > 0.0
	for v: Vector3 in [a, b if correct else c, c if correct else b]:
		s.set_normal(normal if correct else -normal)
		s.add_vertex(v)

static func _band(s: Array[SurfaceTool], lower: PackedVector3Array, upper: PackedVector3Array, inner: Vector3, shaft: bool, shade: int) -> void:
	for i in lower.size():
		var j := (i+1)%lower.size()
		var tint := (4 if i%2 == 0 else (i/2+shade)%3) if shaft else (i+shade)%3
		_tri(s[tint],lower[i],lower[j],upper[j],inner)
		_tri(s[tint],lower[i],upper[j],upper[i],inner)

static func _column(s: Array[SurfaceTool], local: Transform3D, root: Vector3, rise: Vector3, half: float, twist: float, phase: int) -> void:
	var y := rise.normalized()
	var x := Vector3.RIGHT.slide(y).normalized().rotated(y,twist)
	var z := x.cross(y)
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	var corner := [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]
	var crown := local*(root+rise+x*half*.12)
	var inner := local*(root+rise*.46)
	for i in 4:
		for next in [(i+3)%4,(i+1)%4]:
			var q: Vector2 = corner[i].lerp(corner[next],.105)*half
			var edge := x*q.x+z*q.y
			lower.append(local*(root+edge*.86))
			upper.append(local*(root+rise*(.89+q.y/half*.025)+edge))
	_band(s,lower,upper,inner,true,phase)
	for i in 8:
		_tri(s[3+int(i%3 == 0)],upper[i],upper[(i+1)%8],crown,inner)

static func append_cluster(s: Array[SurfaceTool], p: Vector3, radius: float, height: float, basis: Basis = Basis.IDENTITY) -> void:
	# X/Z are in base radii; vertical positions are fractions of total height.
	var local := Transform3D(basis.scaled_local(Vector3(radius,height,radius)*SIZE_FACTOR),p)
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var c := PackedVector3Array()
	var inside := local*Vector3(0,.14,0)
	for i in 8:
		var d := Vector3(cos((i+.5)*TAU/8),0,sin((i+.5)*TAU/8))
		a.append(local*(d*.89))
		b.append(local*(d+Vector3.UP*.15))
		c.append(local*(d*.74+Vector3.UP*(.27+float(i%3)*.016)))
	_band(s,a,b,inside,false,0)
	_band(s,b,c,inside,false,1)
	for i in 8:
		var j := (i+1)%8
		_tri(s[2+i%2],c[i],c[j],local*Vector3(0,.28,0),inside)
		_tri(s[0],a[i],a[j],p,inside)
	_column(s,local,Vector3(-.25,.18,-.21),Vector3(-.07,.82,-.09),.28,.30,1)
	_column(s,local,Vector3(.32,.19,-.12),Vector3(.20,.75,-.10),.265,.17,0)
	_column(s,local,Vector3(-.43,.17,.22),Vector3(-.57,.34,.12),.23,-.33,2)
	_column(s,local,Vector3(.40,.16,.28),Vector3(.54,.44,.17),.25,-.19,1)
	_column(s,local,Vector3(-.04,.14,.48),Vector3(-.09,.43,.45),.23,.29,0)

static func build(radius: float, height: float, depleted: bool = false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var surfaces: Array[SurfaceTool] = []
	for m in materials(depleted):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_material(m)
		surfaces.append(surface)
	append_cluster(surfaces,Vector3.ZERO,radius,height)
	for surface in surfaces:
		surface.index()
		surface.commit(mesh)
	return mesh

# A tiny piece of crystal dislodged from a real seam. Unlike the loose
# five-column resource model, this is one closed, asymmetric cut fragment.
static func build_shard()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	var surfaces:Array[SurfaceTool]=[]
	for material in materials():
		var surf:=SurfaceTool.new()
		surf.begin(Mesh.PRIMITIVE_TRIANGLES);surf.set_material(material)
		surfaces.append(surf)
	const PROFILE=[Vector2(1.,.62),Vector2(.65,1.),Vector2(-.65,1.),Vector2(-1.,.62),Vector2(-1.,-.62),Vector2(-.65,-1.),Vector2(.65,-1.),Vector2(1.,-.62)]
	var rings:Array[PackedVector3Array]=[]
	for i in 4:
		var ring:=PackedVector3Array()
		var y:float=[-.48,-.30,.31,.48][i]
		var radial:float=[.63,1.,.92,.58][i]
		for q:Vector2 in PROFILE:
			ring.append(Vector3(q.x*.32*radial+y*.12,y+q.x*.025,q.y*.24*radial))
		rings.append(ring)
	for i in 3:_band(surfaces,rings[i],rings[i+1],Vector3.ZERO,i==1,i)
	for i in 8:
		var j:=(i+1)%8
		_tri(surfaces[0],rings[0][i],rings[0][j],Vector3(-.0576,-.48,0),Vector3.ZERO)
		_tri(surfaces[3+int(i%3==0)],rings[3][i],rings[3][j],Vector3(.0576,.48,0),Vector3.ZERO)
	for surf in surfaces:
		surf.index();surf.commit(mesh)
	return mesh

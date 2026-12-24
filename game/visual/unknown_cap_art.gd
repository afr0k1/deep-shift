extends RefCounted
## A continuous, unknowable rock cap. Uses only the surveyed outline and visible neighbouring water; never the concealed tile.
## Local 1-unit samples extend into an adaptive landscape to well past the camera far plane.

const ADJACENT: Array[Vector2i] = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const EXTENT := 512.0
const BOTTOM := -0.15
var _size := Vector2i.ZERO
var _surveyed_crown := false
var _dry_ports := PackedVector2Array()
var _line_x: PackedFloat32Array
var _line_z: PackedFloat32Array
var _vertices: PackedVector3Array
var _normals: PackedVector3Array

static func height_at(x: float, z: float) -> float:
	return 1.57 + 0.235*sin(x*0.39+z*0.31) + 0.180*cos(x*0.71-z*0.53) + 0.080*sin(x*1.41+z*1.23)

func _height(x: float,z: float) -> float:
	var base := height_at(x,z)
	if not _surveyed_crown: return base
	# Irregular sediment rises between the authored cut faces, not a rim at
	# the edge rectangle. Fade via material/lighting, not a geometric drop.
	var relief := 0.48 + 0.12*sin(x*2.39+z*.91)*cos(x*.52-z*2.35)
	var point := Vector2(x,z)
	var nearest := INF
	for port in _dry_ports:
		nearest = minf(nearest,port.distance_squared_to(point))
	# Keep the original cap height beside any authored road or open floor;
	# ease up into dark continuous stone only farther away from that edge.
	return base + relief*smoothstep(.86,9.0,nearest)

# Only the already-public silhouette participates. The true tile is deliberately
# not an argument: a concealed wall, ore seam or dry pocket must look identical.
static func wet_islands(shown: Dictionary) -> Dictionary:
	var sites := {}
	for p: Vector2i in shown:
		if shown[p] != "fog": continue
		var liquid := 0
		var surrounded := true
		for side in ADJACENT:
			var neighbour: String = shown.get(p + side, "fog")
			if neighbour == "fog":
				surrounded = false
				break
			if neighbour == "water": liquid += 1
		if surrounded and liquid >= 3: sites[p] = true
	return sites

func make(size: Vector2i, revealed: Dictionary, surveyed_crown := false, dry_ports := PackedVector2Array(), shallows := {}) -> ArrayMesh:
	if size != _size or _vertices.is_empty() or surveyed_crown != _surveyed_crown or _dry_ports != dry_ports:
		_surveyed_crown = surveyed_crown
		_dry_ports = dry_ports
		_reset_grid(size)
	var verts := _vertices.duplicate()
	var norms := _normals.duplicate()
	var indices := PackedInt32Array()
	var lx := _line_x.size()
	for iz in range(_line_z.size()-1):
		for ix in range(lx-1):
			var cell := Vector2i(floori((_line_x[ix]+_line_x[ix+1])*0.5+0.5),floori((_line_z[iz]+_line_z[iz+1])*0.5+0.5))
			if revealed.has(cell) or shallows.has(cell): continue
			var a := iz*lx+ix
			indices.append_array(PackedInt32Array([a,a+1,a+lx,a+1,a+lx+1,a+lx]))
	# Build only the faces actually cut by exposed terrain, not hidden chamber walls.
	for cell in revealed:
		for side in ADJACENT:
			if revealed.has(cell+side) or shallows.has(cell+side): continue
			var unit := Vector2(side)
			var tangent := Vector2(-unit.y,unit.x)
			var center := Vector2(cell)+unit*0.5
			var lo := center-tangent*0.5
			var hi := center+tangent*0.5
			var top_a := Vector3(lo.x,_height(lo.x,lo.y),lo.y)
			var top_b := Vector3(hi.x,_height(hi.x,hi.y),hi.y)
			var foot_a := Vector3(lo.x,BOTTOM,lo.y)
			var foot_b := Vector3(hi.x,BOTTOM,hi.y)
			var normal := Vector3(-unit.x,0,-unit.y)
			var ledge := top_a.lerp(top_b,0.5).lerp(foot_a.lerp(foot_b,0.5),0.44)
			# Break the lit cut face without changing the continuous exposed rim
			# or protruding one millimeter into the player's pocket.
			ledge -= normal*(0.075+0.021*sin(center.x*3.1+center.y*2.7))
			var corners := [top_a,top_b,foot_b,foot_a]
			for i in range(4):
				var a: Vector3 = corners[i]
				var b: Vector3 = corners[(i+1)%4]
				var n := verts.size()
				var facet := (ledge-a).cross(b-a).normalized()
				verts.append_array(PackedVector3Array([a,b,ledge]))
				norms.append_array(PackedVector3Array([facet,facet,facet]))
				indices.append_array(PackedInt32Array([n,n+1,n+2]))

	# A completely enclosed patch of unknown rock among surveyed water should
	# not stand two miners tall. An opaque, low wet outcrop covers the *entire*
	# cell; no simulation tile, model, picking or collision data is consulted.
	var marks := PackedVector2Array()
	if not shallows.is_empty():
		marks.resize(verts.size())
		const N := 8
		for c: Vector2i in shallows:
			var first := verts.size()
			for z in N + 1:
				for x in N + 1:
					var v := Vector2(float(x) / N, float(z) / N)
					var h := _shoal_height(Vector2(c),v)
					var sx := _shoal_height(Vector2(c),v+Vector2(.01,0.))-_shoal_height(Vector2(c),v-Vector2(.01,0.))
					var sz := _shoal_height(Vector2(c),v+Vector2(0.,.01))-_shoal_height(Vector2(c),v-Vector2(0.,.01))
					verts.append(Vector3(c.x+v.x-.5,h,c.y+v.y-.5))
					norms.append(Vector3(-sx,.02,-sz).normalized())
					marks.append(Vector2(1.,clampf(h/.24,0.,1.)))
					if x == N or z == N: continue
					var k := first + z*(N+1) + x
					indices.append_array(PackedInt32Array([k,k+1,k+N+1,k+1,k+N+2,k+N+1]))
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	if not marks.is_empty(): arrays[Mesh.ARRAY_TEX_UV2] = marks
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func _shoal_height(cell: Vector2, uv: Vector2) -> float:
	var p := uv - Vector2(.51,.46)
	var foot := smoothstep(.01,.17,minf(minf(uv.x,1.-uv.x),minf(uv.y,1.-uv.y)))
	var angle := atan2(p.y,p.x)
	var radius := Vector2(p.x*1.14,p.y*.86).length()
	var edge := .33 + .047*sin(3.*angle+cell.x*.17) + .038*cos(5.*angle+cell.y*.13)
	var crown := (1.-smoothstep(edge-.19,edge+.07,radius))
	var weather := .035*sin((uv.x+cell.x)*17.+uv.y*3.)+.024*cos((uv.y+cell.y)*23.-uv.x*9.)
	# Rim meets the neighbouring water height, not a hollow transparent tile.
	return -.009 + foot*crown*(.21+weather)

func _reset_grid(size: Vector2i) -> void:
	_size = size
	_line_x = _axis(size.x)
	_line_z = _axis(size.y)
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	for z in _line_z:
		for x in _line_x:
			_vertices.append(Vector3(x,_height(x,z),z))
			var vertical := Vector3(
				_height(x-0.1,z)-_height(x+0.1,z),
				0.2,
				_height(x,z-0.1)-_height(x,z+0.1))
			_normals.append(vertical.normalized())

func _axis(dimension: int) -> PackedFloat32Array:
	const MARGIN := 6
	var out := PackedFloat32Array()
	var tail := PackedFloat32Array()
	var offset := 1.0
	var step := 1.0
	while offset < EXTENT:
		tail.append(offset)
		step = minf(54.0,step*1.65)
		offset += step
	tail.append(EXTENT)
	for i in range(tail.size()-1,-1,-1):
		out.append(-MARGIN-0.5-tail[i])
	for i in range(-MARGIN,dimension+MARGIN+1):
		out.append(i-0.5)
	for sample in tail:
		out.append(dimension+MARGIN-0.5+sample)
	return out

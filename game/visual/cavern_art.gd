extends RefCounted
## Cutaway geology, flowing liquids and conductive deck plates.
## Mesh coordinates are local; rock relief is sampled continuously in world space.
const RELIEF = preload("res://game/visual/cave_relief.gdshader")
const ROOM_RELIEF = preload("res://game/visual/room_geology.gdshader")
const POWER_DECK = preload("res://game/visual/power_deck.gdshader")
const STRATA = preload("res://game/visual/cave_stone.png")
const ClassicCrystal := preload("res://game/visual/classic_energy_crystal_art.gd")
const AXES = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
const ROCKS = ["dirt","wall","crystal","ore","hard","hard_rock","solid","solid_rock","fog"]
const TALL_ROCK = ["dirt","wall","hard","hard_rock","solid","solid_rock"]
var _rng := RandomNumberGenerator.new()
var _cache := {}
var _materials := {}
var _pick_heights := {}
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()

func _surface(m: ArrayMesh, style: int):
	if _points.is_empty(): return
	if not _materials.has(style):
		var mat := ShaderMaterial.new()
		mat.shader = POWER_DECK if style == 12 else ROOM_RELIEF if style >= 7 else RELIEF
		mat.set_shader_parameter("strata", STRATA)
		mat.set_shader_parameter("style", style)
		_materials[style] = mat
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(m.get_surface_count()-1, _materials[style])
	_points = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()

func _tri(a: Vector3,b: Vector3,c: Vector3, color: Color):
	var n := (c-a).cross(b-a).normalized()
	_points.append(a); _points.append(b); _points.append(c)
	_normals.append(n); _normals.append(n); _normals.append(n)
	_colors.append(color); _colors.append(color); _colors.append(color)

func _bridge(lo: PackedVector3Array, hi: PackedVector3Array, paint: Color):
	for i in lo.size():
		var j := (i+1)%lo.size()
		_tri(lo[i],lo[j],hi[j],paint)
		_tri(lo[i],hi[j],hi[i],paint)

func _cap(ring: PackedVector3Array,center: Vector3,paint: Color):
	for i in ring.size():
		_tri(center,ring[i],ring[(i+1)%ring.size()],paint)

func _rand(a: float,b: float) -> float:
	return _rng.randf_range(a,b)

func _crag(center: Vector3,radii: Vector3,paint: Color,segments: int, layers: int, exponent := .68):
	var previous := PackedVector3Array()
	var phase := _rand(0.,TAU)
	var lean := Vector3(_rand(-.22,.22),0,_rand(-.22,.22))
	var skew := Vector3(_rand(-.20,.20),0,_rand(-.20,.20))
	var ribs := PackedFloat32Array()
	for i in segments: ribs.append(_rand(.86,1.14))
	for k in layers:
		var lat := lerpf(-1.06,1.39,float(k)/(layers-1))
		var y := signf(sin(lat))*pow(absf(sin(lat)),exponent)
		var r := pow(cos(lat),exponent)
		var ring := PackedVector3Array()
		for i in segments:
			var a := TAU*i/segments + phase + _rand(-.05,.05)
			var xx := signf(cos(a))*pow(absf(cos(a)),exponent)
			var zz := signf(sin(a))*pow(absf(sin(a)),exponent)
			var v := Vector3(xx,0,zz)*r*ribs[i]*_rand(.94,1.06)
			v.y = y + v.dot(skew) + _rand(-.085,.085)
			ring.append(center + (v + lean*y)*radii)
		if k: _bridge(previous,ring,paint)
		previous = ring
	_cap(previous,center+(Vector3.UP+lean)*radii,paint)

func _ground(height: float,paint: Color):
	var a := Vector3(-.5,height,-.5)
	var b := Vector3(.5,height,-.5)
	var c := Vector3(.5,height,.5)
	var d := Vector3(-.5,height,.5)
	_tri(a,b,c,paint); _tri(c,d,a,paint)

func _stone(kind: String,mask: int):
	var paint := Color("625346")
	if kind in ["hard","hard_rock"]: paint = Color("514e4a")
	if kind in ["solid","solid_rock"]: paint = Color("35322f")
	if kind == "fog": paint = Color("1f242d")
	var h := _rand(.79,1.04)
	_crag(Vector3(0,.29,0),Vector3(.58,h-.29,.58),paint,16,6,.47)
	for side in 4:
		var dir: Vector3 = AXES[side]
		var span := dir.cross(Vector3.UP)
		var shared := (mask & (1<<side)) != 0
		var anchor := dir*.425+span*_rand(.14,.37)
		var top := _rand(.68,1.04) if shared else _rand(.45,.83)
		_crag(anchor+Vector3.UP*.19,Vector3(.34,top-.19,.34),paint.darkened(_rand(.0,.21)),10,5)
		if shared:
			_crag(dir*.51+Vector3.UP*.5,Vector3(.32,.43,.32),paint.darkened(.04),9,4)
		else:
			for k in 3:
				var pos := dir*_rand(.51,.61)+span*_rand(-.43,.44)
				var s := _rand(.09,.24)
				_crag(pos+Vector3.UP*s*.55,Vector3(s,s*_rand(.94,2.),s),paint.lightened(_rand(.0,.09)),8,4)
			for k in 5:
				var s := _rand(.026,.096)
				_crag(dir*_rand(.65,.82)+span*_rand(-.45,.45),Vector3(s,s*.72,s),paint,6,3)

# Hand-fractured polygon chips: an uneven foot and separately offset bevels
# form split faces with one or two hard edges, rather than tiny round stones.
func _flake(p: Vector3,dims: Vector3,heading: float,tilt: float,col: Color,sides: int = 6):
	var outer := PackedVector3Array()
	var lower := PackedVector3Array()
	var top := PackedVector3Array()
	var phase := _rand(0.,TAU)
	var xform := Basis.from_euler(Vector3(tilt,heading,tilt*.61))
	for i in sides:
		var theta := TAU*float(i)/float(sides)+phase+_rand(-.15,.15)
		var x := cos(theta)*_rand(.74,1.16)
		var z := sin(theta)*_rand(.82,1.09)
		var y := _rand(-.23,.27)
		outer.append(p + xform*(Vector3(x,y,z)*dims))
		lower.append(p + xform*(Vector3(x*.61,-.77+y*.3,z*.68)*dims))
		top.append(p + xform*(Vector3(x*.78+.12,.64+y,z*.83-.10)*dims))
	for i in sides:
		var j := (i+1)%sides
		var face := col.lerp(Color("968375"),_rand(.0,.13)).darkened(_rand(.065,.19))
		_tri(lower[i],lower[j],outer[i],face.darkened(.22))
		_tri(lower[j],outer[j],outer[i],face.darkened(.18))
		_tri(outer[i],outer[j],top[i],face)
		_tri(outer[j],top[j],top[i],face.lightened(.025))
		_tri(p+xform*(Vector3(.06,.68,-.08)*dims),top[i],top[j],col.lightened(.11))

func _debris(kind: String,soil: Color,depth: int,frozen := false):
	var center := Vector3(_rand(-.073,.075),0,_rand(-.067,.075))
	var angle := _rand(0.,TAU)
	var brush := Basis(Vector3.UP,angle)
	var rubble := kind=="rubble"
	if rubble:
		var spoil := Color("6b8c99") if frozen else Color("60564d")
		var altitude := .139 + .089*float(depth-1)
		# A broad, low pile with stepped chip sizes. Ice fractures show as
		# individual slabs from the top camera, not as a raised wall or a decal.
		_crag(center+Vector3.UP*.021,Vector3(.39,altitude*.78,.38),spoil.darkened(.20 if frozen else .18),12,5,.64)
		if frozen:
			for i in 6 + depth:
				var spread := TAU*float(i)/float(6+depth)+_rand(-.16,.16)
				var offset := Vector3(cos(spread)*.27,0,sin(spread)*.25)*_rand(.53,1.04)
				var elevation := altitude*(1.0-offset.length()*1.7)
				_flake(brush*offset+center+Vector3.UP*elevation,
					Vector3(_rand(.106,.150),_rand(.048,.080),_rand(.077,.127)),
					spread+angle+_rand(-.63,.63),_rand(-.21,.23),spoil.lightened(_rand(.05,.32)),6+i%2)
		for i in (27+3*depth):
			var a := _rand(0.,TAU)
			var radius := sqrt(_rand(.018,1.0))
			var radial := Vector3(cos(a)*.35,0,sin(a)*.29)*radius
			var h := altitude*(1.-smoothstep(.06,.98,radius))
			var extent := _rand(.042,.103)*(1.12-.33*radius+.065*float(depth-1))
			_flake(center+brush*radial+Vector3.UP*(h+.034),
				Vector3(extent,_rand(.036,.073),extent*_rand(.69,1.37)),_rand(0.,TAU),_rand(-.32,.37),spoil.lightened(_rand(.0,.17)),5+i%2)
	# Sparse room dressing lives underneath walking height. Rubble tails off
	# into its smaller grades, while ordinary floor never forms a full heap.
	for i in (27 if rubble else 15):
		var r := _rand(.014,.049) if rubble else _rand(.013,.036)
		var scatter := Vector3(_rand(-.411,.411),0,_rand(-.411,.411))
		if i<8 and not rubble:
			scatter = (center*3.2+Vector3(_rand(-.11,.11),0,_rand(-.13,.13))).clamp(Vector3(-.413,0,-.413),Vector3(.413,0,.413))
		var y := _rand(.006,.018) + (0.012 if rubble else 0.)
		_flake(scatter+Vector3.UP*y,Vector3(r,r*_rand(.38,.78),r*_rand(.65,1.03)),_rand(0,TAU),_rand(-.25,.25),soil.lightened(_rand(.03,.24)),5)

func _wall_style(kind: String) -> int:
	if kind in ["hard","hard_rock"]: return 9
	if kind in ["solid","solid_rock"]: return 10
	return 8

# Playable cliff cells: broad black-rock courses, a continuous crown, and
# overlapping faces on joined cells. The low apron still leaves room for crew.
# Gem-bearing walls and unrevealed terrain bypass this pack.
func _wall_pack(kind: String,mask: int) -> void:
	var paint := Color("534b46")
	if kind == "dirt": paint = Color("78533a")
	if kind in ["hard","hard_rock"]: paint = Color("4a4b4e")
	if kind in ["solid","solid_rock"]: paint = Color("3b3b40")
	var rock_style := _wall_style(kind)
	var peak := _rand(2.07,2.38)
	var structure := .40 if rock_style==10 else (.49 if rock_style==9 else .56)
	var bend := Vector3(_rand(-.055,.055),0,_rand(-.055,.055))
	_crag(Vector3(0,.38,0),Vector3(.560,.71,.56),paint.darkened(.16),15,7,.54)
	_crag(Vector3(0,1.15,0)+bend*.35,Vector3(.467,.64,.466),paint.darkened(.062),17,8,.53)
	_crag(Vector3(0,1.48,0)+bend,Vector3(_rand(.43,.48),peak-1.48,_rand(.43,.48)),paint,17,9,structure)
	for i in 4:
		var dir: Vector3 = AXES[i]
		var along := dir.cross(Vector3.UP)
		var shared := (mask & (1<<i)) != 0
		var r := _rand(.252,.325)
		var lower := dir*.365 + along*_rand(-.17,.17)
		# Buttresses stack off-axis, with a different lithology at their foot.
		_crag(lower+Vector3.UP*.30,Vector3(r,_rand(.39,.61),r),paint.darkened(_rand(.07,.22)),10,6,.60)
		var y := _rand(1.29,1.53)
		var inner := dir*(_rand(.34,.44) if shared else _rand(.265,.33))
		var split := along*_rand(.13,.25)
		var profile := Vector3(.29,_rand(.49,.71),.23) if i%2==0 else Vector3(.23,_rand(.49,.71),.29)
		_crag(inner+split+Vector3.UP*y,profile,paint.lerp(Color("635e55"),_rand(.08,.30)),11,7,.52)
		if shared:
			var bridge := dir*_rand(.45,.51)-split*.55
			_crag(bridge+Vector3.UP*_rand(1.0,1.30),Vector3(.29,_rand(.48,.72),.29),paint.darkened(.03),10,6,.55)
		else:
			var fault := dir*.407-split*.93
			_crag(fault+Vector3.UP*_rand(.65,.94),Vector3(.18,_rand(.39,.61),.18),paint.darkened(.19),9,5,.59)
			# Short, staggered shelves on exposed panels. Shale breaks into
			# narrow plates; denser rock shows thicker spalls; bedrock has fewer.
			for k in (4 if rock_style == 8 else (3 if rock_style==9 else 2)):
				var level := .43 + float(k)*.35+_rand(-.096,.092)
				var at := dir*_rand(.415,.49) + along*_rand(-.235,.23) + Vector3.UP*level
				var thickness := _rand(.052,.105) if rock_style==8 else _rand(.12,.19)
				var reach := _rand(.17,.28)
				var dims := Vector3(reach,thickness,.147) if i%2==0 else Vector3(.147,thickness,reach)
				var block := paint.lightened(_rand(.04,.19))
				_flake(at,dims,_rand(-.33,.33),_rand(-.21,.36),block,7)
			for k in 9:
				var s := _rand(.025,.109)
				var toe := dir*_rand(.48,.69) + along*_rand(-.42,.42)
				_flake(toe+Vector3.UP*s*.38,Vector3(s,s*_rand(.38,.84),s*.78),_rand(0.,TAU),_rand(-.31,.27),paint.lightened(_rand(.03,.15)),5+k%2)

func _center_height(mesh: ArrayMesh) -> float:
	var faces := mesh.get_faces()
	var peak := 0.0
	for i in range(0,faces.size(),3):
		var hit = Geometry3D.ray_intersects_triangle(Vector3(0,3.0,0),Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
		if hit != null: peak = maxf(peak,hit.y)
	return peak

func _vein_face(mask: int) -> Vector3:
	for i in [2,1,3,0]:
		if (mask & (1<<i)) == 0:
			return AXES[i]
	return Vector3.BACK

func _mineral_host(kind: String,mask: int) -> void:
	var face := _vein_face(mask)
	var side := face.cross(Vector3.UP)
	var host := Color("55544c") if kind=="crystal" else Color("69554b")
	_crag(-face*.065+Vector3.UP*.355,Vector3(.459,.53,.459),host,16,7,.54)
	_crag(-face*.172+side*.04+Vector3.UP*.638,Vector3(.312,.415,.318),host.darkened(.07),14,6,.47)
	for i in 5:
		var s := -.33+.167*float(i)
		var lower := .22+.063*float(i%3)
		var pos := face*.283+side*s+Vector3.UP*lower
		_crag(pos,Vector3(.154,.19,.175),host.darkened(_rand(.06,.17)),8,5,.59)
	for i in 4:
		var at := face*_rand(.14,.28)+side*_rand(-.22,.21)+Vector3.UP*_rand(.44,.67)
		_flake(at,Vector3(.156,_rand(.044,.094),.144),_rand(-.43,.43),_rand(-.29,.21),host.lightened(_rand(.026,.12)),7)

func _seam_bed(faces: PackedVector3Array,p: Vector3) -> float:
	var peak := 0.02
	for i in range(0,faces.size(),3):
		var hit = Geometry3D.ray_intersects_triangle(p+Vector3.UP*3.0,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
		if hit != null: peak = maxf(peak,hit.y)
	return peak

func _exposed_face(faces: PackedVector3Array,p: Vector3,facing: Vector3) -> float:
	var peak := -.15
	for i in range(0,faces.size(),3):
		var hit = Geometry3D.ray_intersects_triangle(p+facing*3.,-facing,faces[i],faces[i+1],faces[i+2])
		if hit != null: peak = maxf(peak,hit.dot(facing))
	return peak

func _mineral_point(p: Vector3) -> Vector3:
	return p.clamp(Vector3(-.498,.021,-.498),Vector3(.498,1.61,.498))

func _cut_crystal(at: Vector3,heading: Vector3,reach: float,radius: float,twist: float,bright: bool) -> void:
	var along := heading.normalized()
	var u := along.cross(Vector3.BACK).normalized()
	var v := u.cross(along)
	var x := u*cos(twist)+v*sin(twist)
	var z := v*cos(twist)-u*sin(twist)
	# Chunky 1999 silhouette: flat rectangular faces with clipped corners,
	# a short bevel and a broad end, never a long needle.
	const PROFILE := [
		Vector2(1.,.62),Vector2(.65,1.),Vector2(-.65,1.),Vector2(-1.,.62),
		Vector2(-1.,-.62),Vector2(-.65,-1.),Vector2(.65,-1.),Vector2(1.,-.62)]
	var rings: Array[PackedVector3Array] = []
	for row in 4:
		var ring := PackedVector3Array()
		var radial := [.71,1.,.97,.70][row] as float
		var length := [0.,.16,.85,1.][row] as float
		for coord: Vector2 in PROFILE:
			var offset := (x*coord.x+z*coord.y*.89)*radius*radial*ClassicCrystal.SIZE_FACTOR
			var crown := (coord.x*.038+coord.y*.02)*reach if row>=2 else 0.
			ring.append(_mineral_point(at+offset+along*(length*reach+crown)*ClassicCrystal.SIZE_FACTOR))
		rings.append(ring)
	for row in 3:
		for j in 8:
			var k := (j+1)%8
			var pale := .54+.41*cos(float(j)*1.84 + twist*1.03)
			var body := Color("518b1d",.21).lerp(Color("94d73a",.40),pale)
			if row==0: body = body.darkened(.16)
			if row==2: body = body.lerp(Color("baeb6a",.38),.53)
			if not bright: body = body.darkened(.082)
			_tri(rings[row][j],rings[row][k],rings[row+1][k],body)
			_tri(rings[row][j],rings[row+1][k],rings[row+1][j],body)
	var cap := Color("ade75c",.39) if bright else Color("8ecd43",.27)
	_cap(rings[3],_mineral_point(at+along*reach*ClassicCrystal.SIZE_FACTOR),cap)

func _seam(kind: String,mask: int,faces: PackedVector3Array) -> void:
	var gem := kind == "crystal"
	var facing := _vein_face(mask)
	var axis := facing.cross(Vector3.UP)
	var trace := _rand(-.085,.085)
	var spread := _rand(.18,.34)
	for i in 3:
		var u := -.25+.25*float(i)
		var c := facing*(trace+spread*u) + axis*u
		c.y = _seam_bed(faces,c)-.018
		var matrix := Color("52632b",.025) if gem else Color("664039",.018)
		_flake(c,Vector3(.105,.066,.094),_rand(-.35,.35),_rand(-.19,.25),matrix,7)
	if gem:
		# Compact central pair and lower satellite cuts; exposed rock apron
		# remains large and opaque even when every surrounding tile is hidden.
		for i in 7:
			var u := [-.19,-.09,.053,.17,-.135,.018,.137][i] as float
			var front := .08 if i>=4 else 0.
			var c := facing*(trace+spread*u+front)+axis*u
			c.y = _seam_bed(faces,c)-.053
			var main := i in [1,2]
			var reach := _rand(.265,.385) if main else _rand(.093,.215)
			var radius := _rand(.079,.093) if main else _rand(.043,.067)
			var ray := Vector3.UP + facing*_rand(.035,.27) + axis*_rand(-.39,.31)
			_cut_crystal(c,ray,reach,radius,_rand(-.65,.58),main)
	else:
		# Oxidized copper-bearing grains sit inside broken host-rock ridges.
		for i in 24:
			var strand := i%3
			var u := _rand(-.33,.33)
			var c := axis*u + facing*(.025+trace+u*.36+float(strand)*.103+_rand(-.044,.045))
			c.y = _seam_bed(faces,c)-_rand(.011,.026)
			var r := _rand(.024,.081) if i<9 else _rand(.018,.035)
			var dark := Color("8d5032",.018)
			var metal := dark.lerp(Color("d28b4d",.072),_rand(.27,.96))
			var w := r*_rand(.76,1.18)
			_flake(c+Vector3.UP*.016,Vector3(w,r*_rand(.51,1.13),r*.81),_rand(0.,TAU),_rand(-.33,.28),metal,5+i%2)
			if i in [2,4,8,14,19]:
				_flake(c+Vector3.UP*(r*.54+.021),Vector3(w*.42,r*.27,r*.59),_rand(0.,TAU),.15,
					Color("c39459",.09),5)

	# The old PC seam textures show groups of mineral fragments scattered
	# across the rock face, separated by dark host. Seat compact groups on
	# every exposed face, not just the first camera-facing top ridge.
	for direction in 4:
		if mask & (1<<direction): continue
		_face_minerals(gem,faces,AXES[direction],direction)

func _face_minerals(gem: bool, faces: PackedVector3Array, outward: Vector3, direction: int) -> void:
	var lateral := outward.cross(Vector3.UP)
	for group in 3:
		var band := [-.19,.17,-.045][(group+direction)%3] as float
		var height := [.26,.47,.68][group] as float
		var center := lateral*(band+_rand(-.032,.032))+Vector3.UP*(height+_rand(-.035,.035))
		for shard in (3 if gem else 4):
			var spread := [.0,-.045,.050,.020][shard] as float
			var point := center+lateral*spread+Vector3.UP*(.028 if shard==2 else -.012*shard)
			var contact := _exposed_face(faces,point,outward)
			if contact<.08 or contact>.493: continue
			if gem:
				point += outward*(contact-.027)
				var ray := Vector3.UP*.88+outward*.24+lateral*_rand(-.23,.23)
				_cut_crystal(point,ray,_rand(.084,.137),_rand(.036,.054),_rand(-.39,.39),shard==0)
			else:
				point += outward*(contact-.014)
				var copper := Color("87533f",.025).lerp(Color("d28b59",.059),_rand(.4,.96))
				var radius := _rand(.038,.061)
				_flake(point,Vector3(radius,.031,radius*.82),_rand(0.,TAU),_rand(-.3,.3),copper,6)
				if shard==0:
					_flake(point+outward*.018+Vector3.UP*.013,Vector3(radius*.64,.015,radius*.56),
						_rand(0.,TAU),-.22,Color("d8a169",.063),5)


func _instance(mesh: ArrayMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node

func _silt_triangle(a: Vector3,b: Vector3,c: Vector3,first: Color,second: Color,third: Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	_points.append(a); _points.append(c); _points.append(b)
	_normals.append(n); _normals.append(n); _normals.append(n)
	_colors.append(first); _colors.append(third); _colors.append(second)

# A nearly flush bank, not a row of border rocks. Most of the shoreline is
# silt with broken ledges and an occasional low outcrop. The boat grid and
# water plane are unchanged: this is purely decorative relief.
func _waterline(mesh: ArrayMesh,mask: int) -> void:
	var soil := Color("504439")
	var wet := Color("302e2b")
	for i in 4:
		if (mask & (1<<i)) != 0: continue
		var dir: Vector3 = AXES[i]
		var along := dir.cross(Vector3.UP)
		var phase := _rand(0.,TAU)
		var inside := PackedVector3Array()
		var midway := PackedVector3Array()
		var outside := PackedVector3Array()
		var colors := PackedColorArray()
		for j in 9:
			var end := j==0 or j==8
			var u := float(j)/8.-.5 + (0. if end else _rand(-.040,.040))
			var wobble := .5+.5*sin(u*12.+phase)
			var neck := (.010 if end else .018+.061*wobble*_rand(.42,1.08))
			var apron := .013 if end else _rand(.049,.17)
			inside.append(along*u + dir*(.5-neck)+Vector3.UP*(-.007+_rand(0.,.0016)))
			midway.append(along*u + dir*(.503+_rand(-.003,.009))+Vector3.UP*_rand(.0024,.019))
			outside.append(along*u + dir*(.502+apron)+Vector3.UP*.0008)
			colors.append(wet.lerp(soil,_rand(.17,.57)))
		for j in 8:
			var k := j+1
			_silt_triangle(inside[j],inside[k],midway[j],wet,wet,colors[j])
			_silt_triangle(inside[k],midway[k],midway[j],wet,colors[k],colors[j])
			_silt_triangle(midway[j],midway[k],outside[j],colors[j],colors[k],soil)
			_silt_triangle(midway[k],outside[k],outside[j],colors[k],soil,soil)
	_surface(mesh,7)
	for i in 4:
		if (mask & (1<<i)) != 0: continue
		var dir: Vector3 = AXES[i]
		var along := dir.cross(Vector3.UP)
		var dress := _rand(0.,1.)
		var mark := _rand(-.27,.28)
		if dress>.34:
			var inset := _rand(.447,.53)
			var ledge := dir*inset + along*mark+Vector3.UP*_rand(-.037,-.007)
			var clay := Color("49423a").lerp(Color("3a4242"),_rand(.15,.55))
			var span := _rand(.107,.183)
			var keel := _rand(.064,.112)
			var relief := _rand(.022,.048)
			var dims := Vector3(span,relief,keel) if i%2==0 else Vector3(keel,relief,span)
			_flake(ledge,dims,_rand(-.36,.36),_rand(-.22,.19),clay,6)
			if dress>.73:
				_flake(ledge+along*_rand(.077,.134)+dir*.065,Vector3(.080,.035,.086),_rand(0.,TAU),_rand(-.17,.23),clay.lightened(.07),5)
		for j in _rng.randi_range(0,4):
			var r := _rand(.012,.036)
			var pebble := dir*_rand(.48,.641)+along*_rand(-.42,.42)+Vector3.UP*_rand(.001,.019)
			_flake(pebble,Vector3(r,r*_rand(.44,.81),r*.81),_rand(0.,TAU),_rand(-.25,.25),wet.lightened(_rand(.06,.17)),5)
	_surface(mesh,11)

func tile(kind: String, seed: int) -> Node3D:
	return tile_with_neighbors(kind,seed,0)

func tile_with_neighbors(kind: String, seed: int, mask: int, depth: int = 1, frozen_rubble := false) -> Node3D:
	var variant := posmod(seed,9)
	if not kind in ROCKS and not kind in ["water","lava"]: mask = 0
	depth = clampi(depth,1,3) if kind=="rubble" else 0
	frozen_rubble = frozen_rubble and depth > 0
	var key := "%s/%d/%d/%d"%[kind,variant,mask,depth]
	if frozen_rubble:
		key += "/frozen"
	if not _cache.has(key):
		_rng.seed = 19231 + variant*1471 + mask*301
		var m := ArrayMesh.new()
		if kind in ["lava","water"]:
			_ground(-.009,Color.WHITE)
			_surface(m,2 if kind=="lava" else 3)
			if kind == "water":
				_waterline(m,mask)
			else:
				for i in 4:
					if mask & (1<<i): continue
					var dir: Vector3 = AXES[i]
					for j in 7:
						var rad := _rand(.05,.157)
						_crag(dir*.49+dir.cross(Vector3.UP)*(j-3)*.153, Vector3(rad,.65*rad,rad),Color("403d41"),7,3)
				_surface(m,0)
		else:
			var soil := Color("504439")
			_ground(0,soil)
			_surface(m,7 if kind != "fog" else 1)
			if kind not in ROCKS:
				_debris(kind,soil,depth,frozen_rubble)
				_surface(m,11)
				if kind == "rubble":
					_pick_heights[key] = m.get_aabb().end.y
			if kind in ROCKS:
				if kind in TALL_ROCK:
					_rng.seed += (_wall_style(kind)-8)*12641
					_wall_pack(kind,mask)
				elif kind in ["crystal","ore"]:
					_mineral_host(kind,mask)
				else:
					_stone(kind,mask)
				_surface(m,_wall_style(kind) if kind != "fog" else 0)
				_pick_heights[key] = _center_height(m)
				if kind in ["crystal","ore"]:
					_seam(kind,mask,m.get_faces())
					for index in _points.size():
						_points[index] = _mineral_point(_points[index])
					_surface(m,4)
		_cache[key] = m
	var node := _instance(_cache[key])
	if _pick_heights.has(key):
		node.set_meta("pick_height",_pick_heights[key])
	return node

func _rim(pos: Vector3, w: float,d: float,c: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for pair in [Vector2(-w+c,-d),Vector2(w-c,-d),Vector2(w,-d+c),Vector2(w,d-c),Vector2(w-c,d),Vector2(-w+c,d),Vector2(-w,d-c),Vector2(-w,-d+c)]:
		pts.append(pos+Vector3(pair.x,0,pair.y))
	return pts

func _plate(pos: Vector3,w: float,d: float,c: float,h: float,paint: Color):
	var bevel := minf(.013,minf(w,d)*.15)
	var hi := _rim(pos+Vector3.UP*h,w-bevel,d-bevel,c*.91)
	_bridge(_rim(pos,w,d,c),hi,paint.darkened(.23))
	_cap(hi,pos+Vector3.UP*h,paint)

# Short bridges cross the joint only where the network has a real neighbor.
func _road_arm(dir: Vector3, start: float, finish: float, offset: float, half_width: float, y: float, height: float, paint: Color, clip: float):
	var length_half := (finish-start)*.5
	var at := dir*((finish+start)*.5)+dir.cross(Vector3.UP)*offset+Vector3.UP*y
	if absf(dir.x) > .5:
		_plate(at,length_half,half_width,clip,height,paint)
	else:
		_plate(at,half_width,length_half,clip,height,paint)

func _deck_band(y: float, outer_radius: float, inner_radius: float, paint: Color):
	var outer := _rim(Vector3.UP*y,outer_radius,outer_radius,outer_radius*.38)
	var inner := _rim(Vector3.UP*y,inner_radius,inner_radius,inner_radius*.38)
	for i in outer.size():
		var j := (i+1)%outer.size()
		_tri(outer[i],outer[j],inner[j],paint)
		_tri(outer[i],inner[j],inner[i],paint)

func road(powered: bool,mask: int) -> Node3D:
	mask &= 15
	var key := "deck3/%d/%d"%[int(powered),mask]
	if not _cache.has(key):
		var steel := Color("343a3e",0.)
		var aggregate := Color("686d70",0.)
		var corner := Color("4d575b",0.)
		var border := Color("216b78",.28) if powered else Color("444d50",0.)
		var trace := Color("63bccd",.66) if powered else Color("586368",0.)
		var m := ArrayMesh.new()
		# Low, independent octagons with a recessed conductor around each mat.
		# Geometry and insulating joints are identical with or without charge.
		_plate(Vector3(0,.003,0),.429,.429,.165,.025,steel)
		_plate(Vector3(0,.027,0),.406,.406,.154,.009,corner)
		_plate(Vector3(0,.035,0),.348,.348,.132,.007,aggregate)
		_deck_band(.040,.393,.354,border)
		_deck_band(.043,.354,.342,trace)
		for i in 4:
			if not mask & (1<<i):
				continue
			var dir: Vector3 = AXES[i]
			_road_arm(dir,.378,.500,0.,.132,.008,.020,steel,.014)
			_road_arm(dir,.390,.497,0.,.101,.027,.006,aggregate,.008)
			for side in [-1,1]:
				_road_arm(dir,.407,.500,side*.098,.014,.032,.006,trace,.004)
		_surface(m,12)
		_cache[key] = m
	return _instance(_cache[key])

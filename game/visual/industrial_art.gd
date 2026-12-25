extends RefCounted

# Workshop kit. Profiles use local Y as the spindle, dimensions in tiles.
const PAINT = ["17222a","526674","10838a","ffaf18","ccdae0","6afff4","bcff31","ff3820","a55b30","f1e7c1"]
const FOUNDATION := preload("res://game/visual/teleport_foundation.gdshader")
const FOUNDATION_GRAIN := preload("res://game/visual/cave_stone.png")
const U = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var cache = {}
const BLENDER_MODELS = {
	"tool_store": "res://game/assets/buildings/tool_store.glb",
	"power_station": "res://game/assets/buildings/power_station.glb",
	"power_station_expanded": "res://game/assets/power_station_expanded.glb",
	"teleport_pad": "res://game/assets/buildings/teleport_pad.glb",
	"support_station": "res://game/assets/buildings/support_station.glb",
	"upgrade_station": "res://game/assets/upgrade_station.glb",
	"upgrade_station_expanded": "res://game/assets/upgrade_station_expanded.glb",
	"ore_refinery": "res://game/assets/ore_refinery.glb",
	"ore_refinery_expanded": "res://game/assets/ore_refinery_expanded.glb",
	"super_teleport_expanded": "res://game/assets/super_teleport_expanded.glb",
	"super_teleport": "res://game/assets/super_teleport.glb"
}
var blender_cache = {}
var _refinery_hoppers: Dictionary={}
var _teleport_foundation_material: ShaderMaterial

func _refinery_hopper_pivot(expanded:bool)->Vector3:
	return Vector3(0,.33252,-.0975) if expanded else Vector3(0,.326,.105)

# The existing GLB exporter combined the decorative gray hopper with the
# other material cohort. Split the exact 476 hopper triangles without new
# geometry, lost normals or a second overlapping mesh. The envelope comes
# from tools/blender_ore_refinery.py:taper_bin and its authored module scale.
func _refinery_hopper_partition(arr:Array,expanded:bool)->Dictionary:
	var minimum:=Vector3(-.235,.331,-.253) if expanded else Vector3(-.183,.325,-.014)
	var maximum:=Vector3(.235,.513,.056) if expanded else Vector3(.183,.502,.224)
	var vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	var inside:=PackedByteArray();inside.resize(vertices.size())
	for i in vertices.size():
		var v:=vertices[i]
		inside[i]=int(v.x>=minimum.x and v.x<=maximum.x and v.y>=minimum.y and v.y<=maximum.y and v.z>=minimum.z and v.z<=maximum.z)
	var static_indices:=PackedInt32Array();var moving_indices:=PackedInt32Array()
	for i in range(0,indices.size(),3):
		var count:=int(inside[indices[i]])+int(inside[indices[i+1]])+int(inside[indices[i+2]])
		if count==3:
			moving_indices.append_array(indices.slice(i,i+3))
		elif count==0:
			static_indices.append_array(indices.slice(i,i+3))
		else:
			# An unexpected revised asset must not produce missing faces.
			return {"body":arr,"hopper":[]}
	return {"body":_remap_refinery_surface(arr,static_indices),"hopper":_remap_refinery_surface(arr,moving_indices)}

func _remap_refinery_surface(source:Array,indices:PackedInt32Array)->Array:
	if indices.is_empty():return []
	if indices.size()==source[Mesh.ARRAY_INDEX].size():return source
	var map:= {};var old_vertices:=PackedInt32Array();var output_indices:=PackedInt32Array()
	for i in indices:
		if not map.has(i):
			map[i]=old_vertices.size();old_vertices.append(i)
		output_indices.append(map[i])
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_INDEX]=output_indices
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_COLOR,Mesh.ARRAY_TANGENT]:
		var old=source[slot]
		if old==null or old.is_empty():continue
		var data=old.duplicate();data.resize(0)
		for i in old_vertices:
			if slot==Mesh.ARRAY_TANGENT:
				for j in 4:data.append(old[i*4+j])
			else:data.append(old[i])
		arrays[slot]=data
	return arrays

# Imported Blender models already have one mesh per molded material. Keep
# their material boundaries and bake the nearly identity scene transforms.
func _blender(kind: String, powered: bool, level: int) -> ArrayMesh:
	if not BLENDER_MODELS.has(kind): return null
	var cache_key = [kind,powered,level]
	if blender_cache.has(cache_key): return blender_cache[cache_key]
	var source = load(BLENDER_MODELS[kind])
	if not source is PackedScene: return null
	var root: Node3D = source.instantiate()
	var baked := ArrayMesh.new()
	var hopper:=ArrayMesh.new()
	for part in root.find_children("*","MeshInstance3D",true,false):
		var basis: Basis = part.transform.basis
		for i in range(part.mesh.get_surface_count()):
			var arr: Array = part.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for v in vertices.size():
				vertices[v] = part.transform * vertices[v]
				normals[v] = (basis * normals[v]).normalized()
			arr[Mesh.ARRAY_VERTEX] = vertices
			arr[Mesh.ARRAY_NORMAL] = normals
			var material: Material = part.mesh.surface_get_material(i)
			if not powered and material is StandardMaterial3D and material.emission_enabled:
				material = material.duplicate()
				material.emission_enabled = false
				material.albedo_color = material.albedo_color.darkened(.68)
			if kind in ["teleport_pad","support_station","ore_refinery","ore_refinery_expanded","super_teleport","super_teleport_expanded","upgrade_station_expanded","power_station_expanded"] and material.resource_name == "FoundationConcrete":
				if _teleport_foundation_material == null:
					_teleport_foundation_material = ShaderMaterial.new()
					_teleport_foundation_material.shader = FOUNDATION
					_teleport_foundation_material.set_shader_parameter("grain",FOUNDATION_GRAIN)
				material=_teleport_foundation_material
			var parts:Dictionary={"body":arr,"hopper":[]}
			if kind in ["ore_refinery","ore_refinery_expanded"] and part.name=="light" and not arr[Mesh.ARRAY_INDEX].is_empty():
				parts=_refinery_hopper_partition(arr,kind=="ore_refinery_expanded")
			if not parts.body.is_empty():
				baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts.body)
				baked.surface_set_material(baked.get_surface_count()-1,material)
			if not parts.hopper.is_empty():
				hopper.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,parts.hopper)
				hopper.surface_set_material(hopper.get_surface_count()-1,material)
	root.free()
	if hopper.get_surface_count()>0:_refinery_hoppers[cache_key]=hopper
	blender_cache[cache_key] = baked
	return baked

var mats = []
var buckets = {}
var live = 5
var fuel = 6

func _materials():
	var image = Image.create(256,256,false,Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 5729
	var noise = FastNoiseLite.new()
	noise.frequency = 0.049
	for y in 256:
		var brush = rng.randf_range(-0.05,0.05)
		for x in 256:
			var v = clampf(0.90+brush+noise.get_noise_2d(x,y)*0.20+rng.randf_range(-0.07,0.07),0.38,1.0)
			image.set_pixel(x,y,Color(v,v,v))
	for i in 145:
		var p = Vector2i(rng.randi_range(0,255),rng.randi_range(0,255))
		var slope = rng.randf_range(-0.33,0.33)
		for j in rng.randi_range(2,27):
			image.set_pixel((p.x+j)%256,(p.y+int(j*slope)+256)%256,Color(.57,.53,.49))
	image.generate_mipmaps()
	var tex = ImageTexture.create_from_image(image)
	for i in PAINT.size():
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(PAINT[i])
		if i in [5,6,7]:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = 2.4
		else:
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE*2.7
			m.albedo_texture = tex
			m.metallic = 0.61 if i in [1,4,8] else 0.25
			m.roughness = 0.33 if i == 4 else 0.52
		mats.append(m)

func _face(k,a,b,c,d,na,nb=null,nc=null,nd=null):
	if not buckets.has(k):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mats[k])
		buckets[k] = st
	var s = buckets[k]
	var pts = [a,b,c,d]
	var ns = [na,nb,nc,nd] if nb != null else [na,na,na,na]
	var order = [0,2,1,0,3,2] if (b-a).cross(c-a).dot(na)>0 else [0,1,2,0,2,3]
	if c == d or a == d: order.resize(3)
	for i in order:
		s.set_normal(ns[i])
		s.add_vertex(pts[i])

# Closed chamfered shells, with true arc corners and bevel highlight normals.
func _h(k,p,w,h,d,r=0.024,rot=Basis.IDENTITY):
	var b = minf(minf(w,d)*0.22,minf(r*0.52,h*0.29))
	r = clampf(r,b,minf(w,d)*0.48)
	var rings = []
	var nv = []
	for j in 4:
		var ring = []
		var rise = [-h*.5,-h*.5+b,h*.5-b,h*.5][j]
		for quadrant in 4:
			var center = Vector3((w*.5-r)*[1,-1,-1,1][quadrant],rise,(d*.5-r)*[1,1,-1,-1][quadrant])
			for t in 4:
				var a = (quadrant+t/3.0)*PI*.5
				var n = Vector3(cos(a),0,sin(a))
				ring.append(p+rot*(center+n*(r-(b if j in [0,3] else 0.))))
				if j == 0: nv.append(rot*n)
		rings.append(ring)
	for i in 16:
		var ii = (i+1)%16
		for j in 3:
			var f = rings[j]
			var g = rings[j+1]
			var v = rot*U*(j-1)
			var n = (nv[i]+v).normalized()
			var m = (nv[ii]+v).normalized()
			_face(k,f[i],f[ii],g[ii],g[i],n,m,m,n)
	for j in [0,3]:
		var f = rings[j]
		for i in range(1,15,2):
			_face(k,f[0],f[i],f[i+1],f[i+2],rot*U*(-1 if j==0 else 1))

# Lathe a sequence of [height,radius] around an arbitrary axis.
func _turn(k,p,profile,axis=U,count=32):
	var x = (X if absf(axis.x)<.8 else Z).cross(axis).normalized()
	var z = axis.cross(x)
	var ns = []
	for i in count:
		var a = TAU*i/count
		ns.append(x*cos(a)+z*sin(a))
	for j in range(1,profile.size()):
		var low = profile[j-1]
		var hi = profile[j]
		var y0 = p+axis*low[0]
		var y1 = p+axis*hi[0]
		var dy = hi[0]-low[0]
		var dr = low[1]-hi[1]
		for i in count:
			var a = ns[i]
			var b = ns[(i+1)%count]
			var na = (a*dy+axis*dr).normalized()
			var nb = (b*dy+axis*dr).normalized()
			if count <= 8: 
				na = (na+nb).normalized()
				nb = na
			var v0 = y0+a*low[1]
			var v1 = y0+b*low[1]
			var v2 = y1+b*hi[1]
			var v3 = y1+a*hi[1]
			if low[1]==0:
				_face(k,v2,v3,v0,v2,nb,na,na,nb)
			else:
				_face(k,v0,v1,v2,v3,na,nb,nb,na)

func _disc(k,p,r,h,axis=U,n=28):
	var b = minf(.013,minf(.18*r,.24*h))
	_turn(k,p,[[-h*.5,0],[-h*.5,r-b],[-h*.5+b,r],[h*.5-b,r],[h*.5,r-b],[h*.5,0]],axis,n)

func _hose(k,r,points):
	var curve = Curve3D.new()
	for i in points.size():
		var t = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])*.18
		curve.add_point(points[i],-t,t)
	var x = X
	var prev = []
	var pos = points[0]
	var steps = (points.size()-1)*6
	for i in range(steps+1):
		var t = i/6.0
		var c = curve.samplef(t)
		var axis = (curve.samplef(minf(steps/6.,t+.02))-curve.samplef(maxf(0,t-.02))).normalized()
		if absf(x.dot(axis)) > .99: x = U if absf(axis.y)<.8 else Z
		var z = axis.cross(x).normalized()
		x = z.cross(axis)
		var ring = []
		for j in 10: ring.append(x*cos(TAU*j/10)+z*sin(TAU*j/10))
		if i>0:
			for j in 10:
				var a = prev[j-1]
				var b = prev[j]
				var u = ring[j]
				var v = ring[j-1]
				_face(k,pos+a*r,pos+b*r,c+u*r,c+v*r,a,b,u,v)
		prev = ring
		pos = c

func _stripes(p,width,depth):
	_h(0,p,width,.014,depth,.006)
	var cnt = maxi(1,int(width/.067))
	var step = width/(cnt+.4)
	for i in cnt:
		var a = p+X*(-width*.5+i*step)+U*.008
		var f = a+X*step*.36+Z*depth*.46
		var t = a-Z*depth*.46
		_face(3,f,f+X*step*.58,t+X*step*.58,t,U)

func _foot():
	_h(0,U*.058,.92,.11,.91,.139)
	_h(1,U*.114,.886,.044,.878,.121)
	_h(0,U*.137,.815,.027,.819,.105)
	for s in [-1,1]:
		_stripes(Vector3(0,.141,s*.408),.45,.056)
		for t in [-1,1]:
			var p = Vector3(t*.352,.14,s*.34)
			_disc(1,p,.052,.029,U,8)
			_disc(4,p+U*.021,.023,.019,U,6)
		_h(live,Vector3(s*.45,.09,0),.017,.026,.29,.007)

func _fan(p,r):
	_disc(1,p,r,.037)
	_disc(0,p+U*.019,r*.86,.019)
	for i in 9:
		var a = Basis(U,i*TAU/9)
		_h(4,p+U*.032+a*X*r*.495,r*.54,.008,r*.17,.007,a*Basis(U,.37))
	_disc(3,p+U*.039,r*.23,.03)
	_disc(0,p+U*.057,r*.1,.015,U,6)

func _depot(level):
	_h(2,Vector3(0,.368,-.07),.772,.45,.586,.116)
	_h(1,Vector3(0,.377,.193),.575,.422,.129,.054)
	_h(0,Vector3(0,.353,.252),.499,.38,.064,.037)
	for i in 8:
		_h(1,Vector3(0,.22+i*.035,.286),.45,.032,.019,.007)
	_h(3,Vector3(0,.193,.292),.47,.038,.03,.008)
	_h(0,Vector3(0,.586,-.056),.83,.095,.664,.117)
	_h(3,Vector3(0,.65,-.069),.815,.088,.63,.1)
	_h(2,Vector3(0,.694,-.1),.69,.06,.482,.065)
	_fan(Vector3(-.133,.73,-.112),.168)
	for i in 6: _h(0,Vector3(.158,.727,-.27+i*.061),.212,.027,.034,.012)
	_h(3,Vector3(0,.528,.288),.622,.094,.141,.032)
	_h(0,Vector3(0,.529,.36),.45,.065,.016,.005)
	_h(live,Vector3(0,.53,.372),.36,.026,.012,.005)
	for s in [-1,1]:
		var p = Vector3(s*.319,0,.225)
		_h(2,p+U*.338,.135,.362,.187,.041)
		_disc(1,p+U*.381+Z*.094,.049,.04,Z)
		_disc(live,p+U*.381+Z*.12,.028,.018,Z)
		_h(3,p+U*.248,.144,.123,.209,.029)
		_h(1,Vector3(s*.386,.39,-.086),.079,.299,.294,.033)
		for i in 5: _h(0,Vector3(s*.428,.294+.045*i,-.083),.015,.024,.215,.006)
		_hose(3,.021,[Vector3(s*.36,.57,-.254),Vector3(s*.438,.528,-.269),Vector3(s*.439,.258,-.266),Vector3(s*.294,.163,-.261)])
	for i in clampi(level,1,3): _disc(fuel,Vector3(.292-i*.052,.715,.15),.018,.034)
	_disc(1,Vector3(-.31,.737,-.229),.04,.086)
	_disc(7,Vector3(-.31,.8,-.229),.028,.051)

func _power():
	_disc(2,U*.246,.388,.202,U,12)
	_disc(3,U*.354,.34,.058)
	_turn(1,Vector3.ZERO,[[.38,.33],[.412,.33],[.53,.237],[.57,.237],[.57,0]])
	_disc(0,U*.608,.212,.149)
	_disc(fuel,U*.876,.124,.474)
	for i in 5:
		_disc(2,U*(.688+i*.084),.195,.044)
		_disc(4,U*(.715+i*.084),.166,.013)
	for i in 3:
		var a = Basis(U,TAU*i/3+.53)
		var p = a*Z*.231
		_disc(0,p+U*.756,.036,.69)
		_disc(3,p+U*.819,.029,.354)
		_h(3,p+U*.546,.109,.208,.122,.034,a)
		_hose(8,.022,[a*Z*.27+U*.22,a*Z*.37+U*.42,a*Z*.293+U*.62,a*Z*.251+U*.68])
		_h(live,p+U*.54+a*Z*.061,.038,.12,.012,.006,a)
	_disc(0,U*1.092,.295,.088)
	_disc(3,U*1.147,.282,.071)
	_disc(2,U*1.20,.214,.06)
	_disc(1,U*1.24,.14,.044)
	_turn(fuel,Vector3.ZERO,[[1.25,.056],[1.33,.102],[1.421,.078],[1.49,0]],U,6)
	for i in 3:
		var a = Basis(U,i*TAU/3)
		_h(0,U*1.159+a*Z*.263,.125,.095,.10,.018,a)
		_h(7,U*1.16+a*Z*.315,.076,.035,.018,.006,a)
		_h(2,U*.249+a*Z*.37,.245,.152,.113,.034,a)
		for j in 4: _h(0,U*.25+a*(Z*.429+X*(j-.5*3)*.045),.024,.084,.013,.004,a)

func _portal():
	_disc(1,U*.18,.398,.073)
	_disc(live,U*.209,.358,.031)
	_disc(0,U*.23,.336,.024)
	_disc(2,U*.247,.293,.027,U,12)
	_disc(1,U*.261,.25,.016)
	_disc(live,U*.27,.157,.01)
	_disc(0,U*.278,.143,.014)
	_disc(live,U*.29,.064,.015,U,6)
	for i in 3:
		var a = Basis(U,PI+i*TAU/3)
		var p = a*Z*.372
		_h(2,p+U*.266,.194,.23,.173,.047,a)
		_h(3,p+U*.369,.212,.063,.17,.036,a)
		_h(0,p+U*.529,.117,.287,.114,.028,a)
		_h(live,p+U*.53-a*Z*.059,.054,.235,.014,.006,a)
		_h(2,p+U*.728-a*Z*.039,.171,.156,.219,.045,a*Basis(X,-.24))
		_disc(1,p+U*.715-a*Z*.146,.065,.05,a*(-Z))
		_disc(live,p+U*.715-a*Z*.176,.046,.023,a*(-Z))
		_h(3,p+U*.819,.124,.048,.118,.016,a)
		for s in [-1,1]:
			_hose(3,.019,[p+U*.31+a*X*s*.066,p+U*.43+a*(X*s*.085+Z*.039),p+U*.635+a*(X*s*.08+Z*.036),p+U*.73+a*X*s*.063])
		for j in 3:
			_h(4,U*.276+a*Vector3((j-1)*.056,0,.205),.018,.008,.057,.003,a)

func _air():
	_h(2,Vector3(0,.268,0),.82,.238,.594,.095)
	_h(1,Vector3(0,.392,0),.83,.054,.58,.056)
	for s in [-1,1]:
		var p = X*s*.244-Z*.043
		_turn(9,p,[[.411,.136],[.456,.161],[.81,.161],[.849,.148],[.873,.124],[.899,.085],[.91,0]])
		for y in [.49,.759]:
			_disc(0,p+U*y,.171,.053)
			_disc(2,p+U*(y+.017),.175,.016)
		_disc(8,p+U*.924,.06,.064)
		_hose(3,.032,[p+U*.95,p+U*1.043,p*.65+U*1.091,Z*(-.03)+U*1.064,U*.917])
		_h(2,p+U*.616+Z*.157,.079,.194,.028,.013)
		_h(live,p+U*.616+Z*.173,.023,.144,.01,.004)
		_disc(0,p+Z*.347+U*.267,.084,.042,Z)
		_disc(3,p+Z*.377+U*.267,.067,.026,Z)
		_disc(1,p+Z*.399+U*.267,.038,.03,Z,6)
	_h(0,U*.589,.169,.586,.336,.044)
	_h(3,U*.867,.202,.101,.348,.034)
	_disc(1,U*.937,.082,.056)
	_disc(fuel,U*.991,.053,.066)
	_h(2,U*.506+Z*.243,.294,.302,.242,.062)
	_fan(U*.661+Z*.244,.107)
	for i in 4: _h(0,U*(.424+i*.053)+Z*.366,.202,.029,.018,.006)

func building(kind:String,powered:bool,level:int=1)->Node3D:
	var key = [kind,powered,level]
	var model = MeshInstance3D.new()
	model.name = kind
	var authored := _blender(kind,powered,level)
	if authored != null:
		model.mesh = authored
		var bounds:=authored.get_aabb()
		if _refinery_hoppers.has(key):
			var pivot:=Node3D.new();pivot.name="RefineryHopper"
			pivot.position=_refinery_hopper_pivot(kind=="ore_refinery_expanded")
			var moved:=MeshInstance3D.new();moved.name="HopperMesh";moved.mesh=_refinery_hoppers[key]
			moved.position=-pivot.position
			pivot.add_child(moved);model.add_child(pivot)
			bounds=bounds.merge(moved.mesh.get_aabb())
		model.set_meta("pick_extents",bounds.size)
		return model
	if not cache.has(key):
		if mats.is_empty(): _materials()
		live = 5 if powered else 1
		fuel = 6 if powered else 1
		buckets.clear()
		_foot()
		match kind:
			"power_station": _power()
			"teleport_pad": _portal()
			"support_station": _air()
			_: _depot(level)
		var mesh = ArrayMesh.new()
		for st in buckets.values():
			st.index()
			st.commit(mesh)
		cache[key] = mesh
		buckets.clear()
	model.mesh = cache[key]
	model.set_meta("pick_extents",model.mesh.get_aabb().size)
	return model

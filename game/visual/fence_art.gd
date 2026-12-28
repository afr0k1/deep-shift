extends RefCounted
## Compact insulated electrodes. The centers remain walkable to crew.
var _materials := {}
var _box := BoxMesh.new()
var _pylon := CylinderMesh.new()
var _ceramic := ArrayMesh.new()

func _material(color: String, glow: bool) -> StandardMaterial3D:
	var tag := color + str(glow)
	if not _materials.has(tag):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.58
		mat.metallic = 0.46
		mat.emission_enabled = glow
		if glow:
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 1.65
		_materials[tag] = mat
	return _materials[tag]

func _piece(root: Node3D, at: Vector3, extent: Vector3, color: String, round_shape := false, glow := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _pylon if round_shape else _box
	part.material_override = _material(color,glow)
	root.add_child(part)
	part.position = at
	part.scale = extent
	return part

func _ceramic_stack() -> void:
	if _ceramic.get_surface_count() > 0: return
	# Original stepped ceramic bell with rounded lips. Its skirts stay within
	# the previous sleeve envelope; the pair leaves the central lane intact.
	var profile := PackedVector2Array([
		Vector2(.043,.178), Vector2(.051,.187), Vector2(.057,.199),
		Vector2(.044,.211), Vector2(.046,.224), Vector2(.064,.239),
		Vector2(.070,.253), Vector2(.063,.266), Vector2(.044,.272),
		Vector2(.046,.284), Vector2(.064,.299), Vector2(.070,.313),
		Vector2(.063,.326), Vector2(.044,.332), Vector2(.046,.344),
		Vector2(.061,.359), Vector2(.068,.373), Vector2(.062,.386),
		Vector2(.043,.393), Vector2(.046,.412), Vector2(.039,.426)])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(profile.size()-1):
		for step in 16:
			var a := TAU*float(step)/16.0
			var b := TAU*float(step+1)/16.0
			var low := profile[k]
			var high := profile[k+1]
			var p := Vector3(cos(a)*low.x,low.y,sin(a)*low.x)
			var q := Vector3(cos(b)*low.x,low.y,sin(b)*low.x)
			var r := Vector3(cos(b)*high.x,high.y,sin(b)*high.x)
			var t := Vector3(cos(a)*high.x,high.y,sin(a)*high.x)
			for vertex in [p,q,t,q,r,t]: surface.add_vertex(vertex)
	surface.index()
	surface.generate_normals()
	surface.commit(_ceramic)

class ArcDrive extends Node3D:
	# Hand-authored arc stays between the electrode tips. Small local
	# perturbation animates its shape without changing occupied space.
	const POINTS: Array[Vector3] = [
		Vector3(-0.326,0.44,0), Vector3(-0.224,0.481,0.026), Vector3(-0.123,0.413,-0.018),
		Vector3(-0.018,0.466,-0.012), Vector3(0.079,0.432,0.012), Vector3(0.191,0.451,0.022),
		Vector3(0.280,0.42,-0.021), Vector3(0.326,0.44,0),
	]
	var pulse:StandardMaterial3D
	var _last_clock:=-1.
	var _last_site:=Vector2i(-1,-1)
	func pose(seconds:float,site:Vector2i)->void:
		if _last_clock==seconds and _last_site==site:return
		_last_clock=seconds;_last_site=site
		var clock:=maxf(0.,seconds)/.8 # previous normal-speed wall-clock cadence
		var offset:=TAU*posmod(site.x*19+site.y*37,23)/23.
		pulse.emission_energy_multiplier=1.24+.32*sin(clock*17.+offset)+.23*sin(clock*29.+offset*1.7)
		var points:=POINTS.duplicate()
		for i in range(1,points.size()-1):
			var envelope:=sin(PI*float(i)/(points.size()-1))
			points[i]+=Vector3(0.,.008*envelope*sin(clock*11.+offset+i*1.4),.006*envelope*sin(clock*13.+offset-i*1.1))
		for i in get_child_count():
			var a:Vector3=points[i];var b:Vector3=points[i+1];var span:=b-a
			var segment:MeshInstance3D=get_child(i)
			segment.transform=Transform3D(Basis.looking_at(-span.normalized()).scaled_local(Vector3(.018,.018,span.length()+.012)),(a+b)*.5)

func fence(powered: bool) -> Node3D:
	var root := Node3D.new()
	_pylon.height = 1.0
	_pylon.radial_segments = 12
	_ceramic_stack()
	for side in [-1.0,1.0]:
		var x: float = 0.369*side
		_piece(root,Vector3(x,0.038,0),Vector3(0.205,0.075,0.25),"20313d")
		_piece(root,Vector3(x,0.082,0),Vector3(0.174,0.035,0.218),"556473")
		for dx in [-0.061,0.061]:
			for z in [-0.077,0.077]:
				_piece(root,Vector3(x+dx,.104,z),Vector3(.028,.014,.028),"8e9ba3",true)
		_piece(root,Vector3(x,.126,0),Vector3(.137,.050,.137),"253036",true)
		_piece(root,Vector3(x,.151,0),Vector3(.099,.024,.099),"a9b5b7",true)
		_piece(root,Vector3(x,.174,0),Vector3(.126,.032,.126),"c28b32",true)
		var jacket := MeshInstance3D.new()
		jacket.name = "CeramicJacketLeft" if side < 0 else "CeramicJacketRight"
		jacket.mesh = _ceramic
		jacket.material_override = _material("e2d4af",false)
		root.add_child(jacket)
		jacket.position.x = x
		_piece(root,Vector3(x,.418,0),Vector3(.127,.049,.127),"256162",true)
		_piece(root,Vector3(x,.459,0),Vector3(.147,.11,.143),"355d62",true)
		_piece(root,Vector3(x,.492,0),Vector3(.145,.033,.141),"d0a451",true)

		_piece(root,Vector3(x,0.523,0),Vector3(0.106,0.029,0.106),"63deed" if powered else "a84b35",true,true)
		_piece(root,Vector3(x*0.86,0.44,0),Vector3(0.067,0.052,0.059),"85faff" if powered else "4c5c6e",false,powered)
	if powered:
		var arc := ArcDrive.new()
		arc.name = "Arc"
		arc.pulse=_material("9cfcff",true).duplicate() as StandardMaterial3D
		root.add_child(arc)
		for i in range(ArcDrive.POINTS.size()-1):
			var a:=ArcDrive.POINTS[i];var b:=ArcDrive.POINTS[i+1];var span:=b-a
			var segment := _piece(arc,(a+b)*0.5,Vector3(0.018,0.018,span.length()+0.012),"9cfcff",false,true)
			segment.material_override=arc.pulse
			segment.basis = Basis.looking_at(-span.normalized()).scaled_local(segment.scale)
	return root


# Static low-current field, separate from the on-contact discharge.
func field_span(start:Vector3,finish:Vector3)->Node3D:
	var root:=Node3D.new();var prev:=start
	for i in range(1,6):
		var next:=start.lerp(finish,i/5.)+Vector3.UP*([0.,.016,-.012,.013,-.009,0.][i] as float)
		var d:=next-prev
		var part:=_piece(root,(prev+next)*.5,Vector3(.013,.013,d.length()+.003),"67bac9",false,true)
		part.basis=Basis.looking_at(-d.normalized()).scaled_local(part.scale)
		prev=next
	return root

# Fold the existing dark game model into a bundle in the miner's arms.
func carried_section()->Node3D:
	var kit:=fence(false)
	for part:Node3D in kit.get_children():
		part.position.x-=signf(part.position.x)*.255
		part.position.y-=.26
	return kit

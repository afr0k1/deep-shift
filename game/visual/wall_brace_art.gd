extends RefCounted
## Original-PC-inspired Y pillar. Separate installed components retain their
## solid shape while they are positioned; all meshes are authored for this game.
const STEEL := 0
const EDGE := 1
const GOLD := 2
const CHARCOAL := 3
const BOLT := 4
const LENS := 5
const COLORS := ["424e55","8c9ca1","e9b833","272b2e","b4bec0","74c7d2"]
const PARTS := ["Footing","Stem","ForkLeft","ForkRight","HazardPanel","Indicator"]
var _materials: Array[StandardMaterial3D] = []
var _cache := {}
var _stock := BoxMesh.new()
var _fastener := CylinderMesh.new()
var _surfaces := {}

func face(height: float) -> Node3D:
	var level := maxi(5,roundi(height*10.0))
	if not _cache.has(level):
		_cache[level]=_make_parts(level*.1)
	var model := Node3D.new()
	model.name="YWallPillar"
	var data: Dictionary=_cache[level]
	model.set_meta("join_y",data.join_y)
	for name_ in PARTS:
		var pivot := Node3D.new()
		pivot.name=name_
		model.add_child(pivot)
		var mesh := MeshInstance3D.new()
		mesh.mesh=data[name_]
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mesh)
		if name_.begins_with("Fork"):
			mesh.position.y=-float(data.join_y)
	pose(model,1.)
	return model

## All positions derived from actual reinforcing progress. Parts slide into
## seats and two branches unfold; no temporary armor affects simulation.
func pose(model:Node3D,progress:float)->void:
	var p:=clampf(progress,0.,1.)
	var joint:=float(model.get_meta("join_y"))
	var footing:=model.get_node("Footing") as Node3D
	var f:=smoothstep(.01,.19,p)
	footing.visible=p>.005
	footing.position=Vector3(0,-.045*(1.-f),.22*(1.-f))
	var stem:=model.get_node("Stem") as Node3D
	var s:=smoothstep(.13,.57,p)
	stem.visible=p>.12
	stem.position=Vector3(0,-joint*.66*(1.-s),.12*(1.-s))
	for side in [-1,1]:
		var wing:=model.get_node("ForkLeft" if side<0 else "ForkRight") as Node3D
		var a:=smoothstep(.41+.045*float(side+1),.85,p)
		wing.visible=a>.005
		wing.position=Vector3(0,joint,.13*(1.-a))
		wing.rotation.z=float(side)*.51*(1.-a)
	var plate:=model.get_node("HazardPanel") as Node3D
	var h:=smoothstep(.65,.94,p)
	plate.visible=h>.005
	plate.position=Vector3(0,.09*(1.-h),.20*(1.-h))
	var lens:=model.get_node("Indicator") as Node3D
	var l:=smoothstep(.85,1.,p)
	lens.visible=l>.005
	lens.position=Vector3(0,.06*(1.-l),.13*(1.-l))
	model.set_meta("installation_progress",p)

func _commit_part()->ArrayMesh:
	var mesh:=ArrayMesh.new()
	for color in _surfaces:
		var surf:SurfaceTool=_surfaces[color]
		surf.set_material(_materials[color]);surf.index();surf.commit(mesh)
	_surfaces.clear()
	return mesh

func _make_parts(height:float)->Dictionary:
	_surfaces.clear()
	if _materials.is_empty():
		for i in COLORS.size():
			var mat:=StandardMaterial3D.new()
			mat.albedo_color=Color(COLORS[i]);mat.roughness=.55 if i!=LENS else .22;mat.metallic=.42 if i!=LENS else .06
			_materials.append(mat)
	var high:=height*.90
	var base:=minf(.15,high*.20)
	var join:=lerpf(base,high,.55)
	var data:Dictionary={"join_y":join}
	# Broad LEGO-style stepped footing with visible anchor plates.
	_block(STEEL,Vector3(0,base*.42,.072),Vector3(.43,.11,.26))
	_block(EDGE,Vector3(0,base*.76,.078),Vector3(.35,.07,.224))
	_block(CHARCOAL,Vector3(0,base*.14,.072),Vector3(.47,.032,.27))
	for x in [-.144,.144]:
		_block(GOLD,Vector3(x,base*.78,.204),Vector3(.084,.072,.028))
		_peg(Vector3(x,base*.78,.225),.018)
	data.Footing=_commit_part()
	# Y's main vertical spine and bearing rail. Strut width is deliberately
	# narrower than the cave tile, leaving actual rock visible on both sides.
	_girder(STEEL,Vector3(0,base,.01),Vector3(0,join,.01),.255,.16)
	_girder(EDGE,Vector3(-.097,base+.02,.11),Vector3(-.097,join-.015,.11),.033,.036)
	_girder(EDGE,Vector3(.097,base+.02,.11),Vector3(.097,join-.015,.11),.033,.036)
	_girder(CHARCOAL,Vector3(0,base+.018,.114),Vector3(0,join-.02,.114),.14,.045)
	_block(STEEL,Vector3(0,join,.08),Vector3(.285,.12,.19))
	_block(EDGE,Vector3(0,join+.026,.182),Vector3(.228,.048,.036))
	for x in [-.092,.092]:_peg(Vector3(x,join,.212),.025)
	data.Stem=_commit_part()
	for side in [-1,1]:
		var sign_:=float(side)
		var a:=Vector3(sign_*.045,join,.029)
		var b:=Vector3(sign_*.306,high-.027,.033)
		_girder(STEEL,a,b,.208,.18)
		_girder(EDGE,a+Vector3(sign_*.055,0,.105),b+Vector3(sign_*.055,-.02,.105),.037,.028)
		_girder(CHARCOAL,a+Vector3(-sign_*.025,.026,.13),b+Vector3(-sign_*.025,-.026,.13),.082,.031)
		_block(STEEL,Vector3(sign_*.305,high,.025),Vector3(.29,.103,.25))
		_block(GOLD,Vector3(sign_*.305,high+.049,.025),Vector3(.26,.066,.215))
		_block(EDGE,Vector3(sign_*.305,high+.085,.025),Vector3(.224,.024,.20))
		for xx in [-.064,.064]:_peg(Vector3(sign_*.305+xx,high,.159),.017)
		data["ForkLeft" if side<0 else "ForkRight"]=_commit_part()
	# Central high-contrast hazard strip, framed to read as the original
	# warning plate, not a row of neon lamps or a diagonal X.
	var center:=lerpf(base,join,.54)
	var panel_h:=maxf(.14,(join-base)*.70)
	_block(EDGE,Vector3(0,center,.155),Vector3(.218,panel_h+.042,.048))
	_block(GOLD,Vector3(0,center,.186),Vector3(.176,panel_h,.027))
	var rows:=maxi(2,roundi(panel_h/.102))
	for i in rows:
		var yy:=center-panel_h*.5+(float(i)+.5)*panel_h/float(rows)
		_block(CHARCOAL,Vector3(0,yy,.206),Vector3(.132,minf(.049,panel_h/float(rows)*.50),.013),-.47)
	for yy in [center-panel_h*.5-.013,center+panel_h*.5+.013]:_peg(Vector3(0,yy,.206),.018)
	data.HazardPanel=_commit_part()
	_block(CHARCOAL,Vector3(0,join+.056,.206),Vector3(.144,.102,.069))
	_block(EDGE,Vector3(0,join+.056,.244),Vector3(.12,.078,.024))
	_block(LENS,Vector3(0,join+.056,.259),Vector3(.091,.055,.014))
	data.Indicator=_commit_part()
	return data

func _peg(p:Vector3,radius:float)->void:
	_fastener.radial_segments=8;_fastener.rings=0;_fastener.height=1.;_fastener.top_radius=.5;_fastener.bottom_radius=.5
	var orient:=Basis(Vector3.RIGHT,PI*.5).scaled_local(Vector3(radius*2.,.019,radius*2.))
	_append(BOLT,_fastener,Transform3D(orient,p))
func _girder(color:int,low:Vector3,high:Vector3,width:float,deep:float)->void:
	var d:=high-low
	_block(color,(low+high)*.5,Vector3(width,d.length(),deep),atan2(-d.x,d.y))
func _block(color:int,p:Vector3,size:Vector3,angle:=0.)->void:
	_append(color,_stock,Transform3D(Basis(Vector3.BACK,angle).scaled_local(size),p))
func _append(color:int,mesh:Mesh,tf:Transform3D)->void:
	if not _surfaces.has(color):
		var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES);_surfaces[color]=tool
	var tool:SurfaceTool=_surfaces[color]
	var src:=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=src[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=src[Mesh.ARRAY_NORMAL]
	var indexes:PackedInt32Array=src[Mesh.ARRAY_INDEX]
	var normal_basis:=tf.basis.inverse().transposed()
	for i in indexes:
		tool.set_normal((normal_basis*normals[i]).normalized());tool.add_vertex(tf*positions[i])

extends RefCounted
## Model-space upgrade kits. New geometry follows the original moving pivots.
const Industrial = preload("res://game/visual/industrial_art.gd")
const Y = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const TAG = "FieldUpgrade"
var _source = Industrial.new()
var _cache: Dictionary = {}

func apply(rig: Node3D, kind: String, upgraded: bool, engine := false, independent := false) -> void:
	if kind in ["granite_grinder", "chrome_crusher"]:
		_twin_heavy_auger(rig,kind,upgraded)
		return
	if kind == "small_digger":
		_digger_running_gear(rig,engine if independent else upgraded,upgraded)
	var pivots := ["TipBed"] if kind == "small_truck" else ["Bit","BitRight","BitCenter"] if kind == "small_digger" else []
	for i in pivots.size():
		var pivot := rig.find_child(pivots[i],true,false) as Node3D
		if pivot == null: continue
		if kind == "small_truck":
			var stock := pivot.get_node_or_null("TipBedGeometry") as Node3D
			if stock != null: stock.visible = not upgraded
		var m := pivot.get_node_or_null(TAG) as MeshInstance3D
		if m == null:
			if not upgraded: continue
			m = MeshInstance3D.new()
			m.name = TAG
			m.mesh = _get_kit("bed" if kind=="small_truck" else "left" if i==0 else "right")
			pivot.add_child(m)
		m.visible = upgraded

func apply_scanner(rig:Node3D,installed:bool,pending:=false,truck:=false,walker:=false,hover:=false,dozer:=false,cutter:=false)->Node3D:
	var name_key:="CutterScanner" if cutter else "DozerScanner" if dozer else "HoverScanner" if hover else "GrinderScanner" if walker else "TruckScanner" if truck else "DiggerScanner"
	var mount:=rig.find_child(name_key,true,false) as Node3D
	if mount==null and (installed or pending):
		mount=Node3D.new()
		mount.name=name_key
		var host:Node3D=rig
		if walker:
			var foot:=rig.find_child("FootLeft",true,false) as Node3D
			if foot!=null:host=foot.get_parent()
		if hover:
			var socket:=rig.find_child("ScannerMount",true,false) as Node3D
			if socket!=null:host=socket
		host.add_child(mount)
		mount.position=Vector3(.27,.64,-.60) if cutter else Vector3(0,.61,-.53) if dozer else Vector3.ZERO if hover else Vector3(.218,.712,-.276) if walker else Vector3(.265,.425,.09) if truck else Vector3(.289,.49,-.19)
		if not dozer:
			var base:=MeshInstance3D.new()
			base.mesh=_get_kit("scanner_base")
			mount.add_child(base)
		var dish:=MeshInstance3D.new()
		dish.name="ScannerAntenna"
		dish.mesh=_get_kit("dozer_scanner_dish" if dozer else "scanner_antenna")
		dish.position=Vector3(0,.385,-.084) if dozer else Vector3(0,.095,0)
		mount.add_child(dish)
	if mount!=null:mount.visible=installed
	return mount

func apply_dozer_rack(rig:Node3D,installed:bool)->void:
	var rack:=rig.get_node_or_null("DozerSpoiler") as MeshInstance3D
	if rack==null and installed:
		rack=MeshInstance3D.new()
		rack.name="DozerSpoiler"
		rack.mesh=_get_kit("dozer_scanner_rack")
		rack.position=Vector3(0,.61,-.53)
		rig.add_child(rack)
	if rack!=null:rack.visible=installed

func apply_dozer_cargo(rig:Node3D,installed:bool,pending:=false)->Node3D:
	var kit:=rig.get_node_or_null("DozerCargoKit") as MeshInstance3D
	if kit==null and (installed or pending):
		kit=MeshInstance3D.new()
		kit.name="DozerCargoKit"
		kit.mesh=_get_kit("dozer_cargo")
		rig.add_child(kit)
	if kit!=null:kit.visible=installed
	return kit

func apply_dozer_engine(rig:Node3D,installed:bool,pending:=false)->Node3D:
	var kit:=rig.get_node_or_null("DozerEngineKit") as MeshInstance3D
	if kit==null and (installed or pending):
		kit=MeshInstance3D.new()
		kit.name="DozerEngineKit"
		kit.mesh=_get_kit("dozer_engine")
		rig.add_child(kit)
		for j in 4:
			var side:float=-1.0 if j<2 else 1.0
			var fan:=MeshInstance3D.new()
			fan.name="DozerFan%d"%j
			fan.mesh=_get_kit("truck_fan")
			fan.position=Vector3(side*.32,.700+float(j%2)*.103,-.731)
			kit.add_child(fan)
	if kit!=null:kit.visible=installed
	return kit

func apply_truck_engine(rig:Node3D,installed:bool,pending:=false)->Node3D:
	var pod:=rig.get_node_or_null("TruckEngineKit") as MeshInstance3D
	if pod==null and (installed or pending):
		pod=MeshInstance3D.new()
		pod.name="TruckEngineKit"
		pod.mesh=_get_kit("truck_engine")
		rig.add_child(pod)
		for i in 2:
			var fan:=MeshInstance3D.new()
			fan.name="EngineFan%d"%i
			fan.mesh=_get_kit("truck_fan")
			fan.position=Vector3(-.306 if i==0 else .306,.402,-.503)
			pod.add_child(fan)
	if pod!=null:pod.visible=installed
	return pod

func apply_hover_engine(rig:Node3D,installed:bool,pending:=false)->Node3D:
	var booster:=rig.get_node_or_null("HoverEngineKit") as MeshInstance3D
	if booster==null and (installed or pending):
		booster=MeshInstance3D.new()
		booster.name="HoverEngineKit"
		booster.mesh=_get_kit("hover_engine")
		rig.add_child(booster)
	if booster!=null:booster.visible=installed
	return booster

func _twin_heavy_auger(rig: Node3D, kind: String, upgraded: bool) -> void:
	var chrome := kind == "chrome_crusher"
	var primary := rig.find_child("DrillMount" if chrome else "Bit",true,false) as Node3D
	if primary == null:
		return
	var parent := primary.get_parent()
	var twin := parent.get_node_or_null("DrillMountRight" if chrome else "BitRight") as Node3D
	if upgraded and twin == null:
		var stock := primary.transform
		primary.set_meta("stock_auger_transform",stock)
		twin = primary.duplicate() as Node3D
		twin.name = "DrillMountRight" if chrome else "BitRight"
		if chrome:
			twin.get_node("DrillCarriage/DrillHead").name = "DrillHeadRight"
		parent.add_child(twin)
	if twin == null:
		return
	primary.transform = primary.get_meta("stock_auger_transform")
	twin.visible = upgraded
	if upgraded:
		var spacing := .215 if chrome else .154
		primary.position.x = -spacing
		twin.position.x = spacing
		# Keep both bits in the original nose width and at the original reach.
		var reduction := .76 if chrome else .79
		primary.scale *= Vector3(reduction,reduction,1.0)
		twin.scale = primary.scale

func _digger_running_gear(rig: Node3D, wheels: bool, drill: bool) -> void:
	# The retail six-wheel chassis has a third axle between the existing two.
	# Reuse our own molded tire meshes so all six match and roll independently.
	for side in 2:
		var front := rig.find_child("Wheel%d" % side,true,false) as Node3D
		var rear := rig.find_child("Wheel%d" % (side+2),true,false) as Node3D
		if front == null or rear == null: continue
		var parent := front.get_parent()
		var middle := parent.get_node_or_null("Wheel%d" % (side+4)) as Node3D
		if middle == null and wheels:
			middle = front.duplicate() as Node3D
			middle.name = "Wheel%d" % (side+4)
			middle.position = (front.position+rear.position)*.5
			parent.add_child(middle)
		if middle != null: middle.visible = wheels
		var axle := parent.get_node_or_null("UpgradeMiddleAxle") as MeshInstance3D
		if axle == null and wheels:
			axle = MeshInstance3D.new()
			axle.name = "UpgradeMiddleAxle"
			axle.mesh = _get_kit("axle")
			axle.position = Vector3(0,front.position.y,(front.position.z+rear.position.z)*.5)
			parent.add_child(axle)
		if axle != null: axle.visible = wheels
	var left := rig.find_child("CutterSlideLeft",true,false) as Node3D
	if left == null: return
	var center := left.get_parent().get_node_or_null("CutterSlideCenter") as Node3D
	if center == null and drill:
		center = left.duplicate() as Node3D
		center.name = "CutterSlideCenter"
		center.position.x = 0
		center.get_node("Bit").name = "BitCenter"
		left.get_parent().add_child(center)
	if center != null: center.visible = drill

func cargo_offsets(count: int) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for i in clampi(count,0,6):
		var x := -.115 if i%2 == 0 else .115
		var z := .115+float(i/2)*.154
		spots.append(Vector3(x,.071,z))
	return spots

func _get_kit(kind: String) -> ArrayMesh:
	if _cache.has(kind): return _cache[kind]
	if _source.mats.is_empty(): _source._materials()
	_source.buckets.clear()
	if kind == "bed":
		_bed()
	elif kind=="truck_fan":
		_source._disc(0,Vector3.ZERO,.022,.008,Z,20)
		for j in 5:
			var a:=float(j)*TAU/5.0
			_source._h(4,Vector3(cos(a)*.015,sin(a)*.015,-.005),.026,.007,.006,.002,Basis(Z,a+.32))
		_source._disc(1,Vector3(0,0,-.010),.006,.010,Z,16)
	elif kind=="truck_engine":
		# Two small rear-facing engine nacelles, mounted to fixed chassis,
		# not the hinged bed. Stay within the tire width and below cargo.
		for side in [-1,1]:
			var x:float=side*.306
			_source._h(0,Vector3(x,.352,-.35),.112,.066,.235,.014)
			_source._disc(2,Vector3(x,.402,-.35),.057,.195,Z,24)
			_source._disc(3,Vector3(x,.402,-.449),.063,.045,Z,24)
			_source._disc(0,Vector3(x,.402,-.478),.045,.014,Z,24)
			_source._disc(4,Vector3(x,.402,-.490),.027,.014,Z,20)
			_source._disc(1,Vector3(x,.402,-.252),.052,.022,Z,24)
			for j in 3:
				_source._disc(0,Vector3(x,.402,-.39+j*.040),.062,.013,Z,24)
	elif kind=="hover_engine":
		# Independent rear propulsion pack, below driver/antenna and clear
		# of the recessed lift impellers. Model is our own adaptation.
		for side in [-1,1]:
			var x:float=side*.245
			_source._h(0,Vector3(x,.217,-.265),.100,.075,.160,.012)
			_source._disc(2,Vector3(x,.249,-.278),.050,.158,Z,24)
			_source._disc(3,Vector3(x,.249,-.358),.054,.031,Z,24)
			_source._disc(0,Vector3(x,.249,-.383),.040,.015,Z,24)
			_source._disc(4,Vector3(x,.249,-.392),.024,.012,Z,20)
			for j in 3:
				_source._disc(1,Vector3(x,.249,-.218-j*.037),.054,.013,Z,20)
	elif kind=="dozer_cargo":
		# Two shallow individual open bins on either end of the rear wing.
		for side in [-1,1]:
			var x:float=side*.237
			_source._h(4,Vector3(x,.997,-.62),.191,.032,.205,.007)
			for edge in [-1,1]:
				_source._h(0,Vector3(x+float(edge)*.100,1.036,-.62),.025,.070,.218,.006)
				_source._h(0,Vector3(x,1.036,-.62+float(edge)*.109),.192,.070,.024,.006)
			_source._h(2,Vector3(x,.967,-.62),.185,.028,.175,.006)
	elif kind=="dozer_engine":
		# Two stacked propulsion pods on each external bracket under the
		# raised rear wing, as seen on the original upgraded PC rig.
		for side in [-1,1]:
			var x:float=side*.32
			_source._h(0,Vector3(x,.745,-.516),.068,.217,.092,.012)
			for j in 2:
				var y:=.700+float(j)*.103
				_source._disc(1,Vector3(x,y,-.624),.049,.174,Z,24)
				_source._disc(4,Vector3(x,y,-.712),.052,.032,Z,24)
				_source._disc(0,Vector3(x,y,-.73),.035,.010,Z,24)
				_source._disc(2,Vector3(x,y,-.544),.050,.019,Z,24)
				for k in 2:
					_source._disc(0,Vector3(x,y,-.580-k*.055),.050,.012,Z,24)
	elif kind=="dozer_scanner_rack":
		# Windows screenshot shows the upgrade rack above the rear wheels,
		# well behind the protective cage, with a circular lime radar.
		for side in [-1,1]:
			var x:float=side*.268
			_source._h(2,Vector3(x,.035,0),.108,.060,.158,.012)
			_source._h(0,Vector3(x,.160,-.046),.079,.315,.073,.009,Basis(X,-.24))
			_source._h(4,Vector3(x,.308,-.084),.108,.045,.112,.010)
		_source._h(2,Vector3(0,.320,-.084),.650,.067,.175,.012)
		_source._h(0,Vector3(0,.357,-.084),.634,.031,.153,.008)
		for j in 9:
			_source._h(3 if j%2==0 else 0,Vector3((j-4)*.068,.357,-.001),.065,.031,.016,.002)
		_source._disc(4,Vector3(0,.378,-.084),.064,.026,Y,24)
	elif kind=="dozer_scanner_dish":
		_source._h(0,Vector3(0,.055,0),.073,.123,.064,.010)
		_source._disc(2,Vector3(0,.155,0),.166,.047,Z,40)
		_source._disc(4,Vector3(0,.155,.032),.149,.032,Z,40)
		_source._disc(6,Vector3(0,.155,.054),.123,.013,Z,40)
		_source._disc(3,Vector3(0,.155,.065),.025,.018,Z,20)
		for j in 4:
			var a:=float(j)*TAU/4
			_source._disc(1,Vector3(cos(a)*.151,.155+sin(a)*.151,.059),.012,.013,Z,12)
	elif kind=="scanner_base":
		_source._h(0,Vector3.ZERO,.126,.040,.152,.012)
		_source._h(2,Vector3(0,.034,0),.109,.047,.124,.011)
		_source._disc(3,Vector3(0,.068,0),.046,.026,Y,18)
	elif kind=="scanner_antenna":
		_source._h(0,Vector3.ZERO,.067,.039,.061,.009)
		_source._disc(4,Vector3(0,.026,0),.032,.034,Y,18)
		# Compact directional sensor, mounted on the running gear, not a floating icon.
		_source._h(2,Vector3(0,.063,.021),.112,.083,.045,.014)
		_source._h(1,Vector3(0,.064,.043),.098,.070,.023,.009)
		for y in [-.018,.0,.018]:
			_source._h(6,Vector3(0,.066+y,.055),.079,.007,.004,.002)
	elif kind == "axle":
		_source._disc(1,Vector3.ZERO,.022,.67,X,24)
		for side in [-1,1]:
			_source._h(0,Vector3(side*.22,.045,0),.09,.11,.08,.008)
			_source._disc(4,Vector3(side*.29,0,0),.037,.04,X,24)
	else:
		_bit(-1 if kind=="left" else 1)
	var mesh := ArrayMesh.new()
	for st in _source.buckets.values():
		st.index()
		st.commit(mesh)
	_cache[kind] = mesh
	_source.buckets.clear()
	return mesh

func _bed() -> void:
	# Separate open hoppers on the retained tipping axle, not a single bed
	# with taller extensions. Each half still carries three existing slots.
	_source._h(0,Vector3(0,.00,.275),.516,.064,.516,.014)
	_source._h(1,Vector3(0,.035,.275),.492,.042,.497,.008)
	for side in [-1,1]:
		var x := float(side)*.158
		_hopper(x)
		for z in [.103,.449]:
			_source._h(0,Vector3(x,.049,z),.198,.054,.083,.01)
			_source._disc(4,Vector3(x+float(side)*.12,.048,z),.019,.016,X*float(side),16)
	_source._h(0,Vector3(0,-.021,.028),.426,.032,.048,.009)

func _hopper(x: float) -> void:
	var bottom: Array[Vector3] = []
	var top: Array[Vector3] = []
	var inside_bottom: Array[Vector3] = []
	var inside_top: Array[Vector3] = []
	for uv in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		bottom.append(Vector3(x+uv.x*.102,.032,.275+uv.y*.203))
		top.append(Vector3(x+uv.x*.147,.247,.275+uv.y*.265))
		inside_bottom.append(Vector3(x+uv.x*.091,.052,.275+uv.y*.188))
		inside_top.append(Vector3(x+uv.x*.134,.247,.275+uv.y*.250))
	for edge in 4:
		var next := (edge+1)%4
		var normal := (top[edge]+top[next]-Vector3(x*2,.494,.55)).normalized()
		var sloped := (normal+Y*.23).normalized()
		_source._face(1,bottom[edge],bottom[next],top[next],top[edge],sloped)
		_source._face(4,inside_bottom[edge],inside_bottom[next],inside_top[next],inside_top[edge],(-normal+Y*.23).normalized())
		_source._face(4,top[edge],top[next],inside_top[next],inside_top[edge],Y)
	_source._face(0,bottom[0],bottom[1],bottom[2],bottom[3],-Y)
	_source._face(1,inside_bottom[0],inside_bottom[1],inside_bottom[2],inside_bottom[3],Y)
	for j in 3:
		_source._h(4,Vector3(x,.056,.132+j*.143),.164,.012,.014,.003)
		for wing in [-1,1]:
			# Restrained molded side gussets, below the rim.
			_source._h(0,Vector3(x+float(wing)*.133,.170,.132+j*.143),.020,.080,.027,.004,Basis(Z,-float(wing)*.18))

func _bit(side: int) -> void:
	var axis := X*side
	# Sleeve, keyed endcap and carbide wedges all rotate about the factory axle.
	_source._disc(0,axis*.043,.081,.026,axis,24)
	_source._disc(2,axis*.058,.075,.026,axis,24)
	_source._disc(1,axis*.074,.063,.017,axis,24)
	_source._disc(3,axis*.085,.040,.014,axis,12)
	_source._disc(0,axis*.094,.025,.012,axis,12)
	_source._disc(4,axis*.103,.015,.013,axis,8)
	for i in 8:
		var rot := Basis(X,i*TAU/8)
		var axle := rot*Y
		_source._h(1,axis*.062+axle*.082,.025,.035,.04,.008,rot)
		_source._h(4,axis*.065+axle*.100,.015,.019,.027,.004,rot*Basis(X,.22))
		_source._disc(4,axis*.085+axle*.051,.008,.013,axis,12)

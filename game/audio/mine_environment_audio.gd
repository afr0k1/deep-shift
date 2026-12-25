extends RefCounted
## Pure audio source selection. A real powered structure or revealed
## water/lava tile owns a location; sound cannot reveal concealed geology.
const STRUCTURE_CUES:=["base_power_loop","base_air_loop","base_refinery_loop","base_scan_loop"]
const CUES := STRUCTURE_CUES+["cavern_water_loop","cavern_lava_loop"]
const TARGET_GAIN := {"base_power_loop":.39,"base_air_loop":.34,"base_refinery_loop":.58,
	"base_scan_loop":.30,"cavern_water_loop":.38,"cavern_lava_loop":.38}

# Scalar snapshot comparisons detect in-place edits without hash collisions.
# Copy only on a terrain/visibility change; moving the camera reprojects only
# the already-discovered liquids, in original tile insertion order.
var _map_id:=0
var _terrain:Dictionary={}
var _known:Dictionary={}
var _fog:=false
var _liquids:Dictionary={}
var _spatial:Dictionary={}
var _view:Array=[]

func sample(sim, camera: Camera3D) -> Dictionary:
	var groups: Dictionary = {}
	if not is_instance_valid(camera) or not camera.is_inside_tree():
		return groups
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var center := viewport_size * .5
	if center.x <= .0 or center.y <= .0: return groups
	var casting: Dictionary = {}
	for worker in sim.workers:
		if worker.state in ["refinery_processing","auto_refine_cast"] and worker.path.is_empty() and float(worker.progress) > 0.0:
			casting[worker.target] = true
	for cell in sim.structures:
		var b: Dictionary = sim.structures[cell]
		if not b.get("powered",false) or (sim.fog_enabled and not sim.revealed.has(cell)): continue
		var cue := ""
		match b.kind:
			"power_station": cue = "base_power_loop"
			"support_station": cue = "base_air_loop"
			"geological_center": cue = "base_scan_loop"
			"ore_refinery":
				if casting.has(cell): cue = "base_refinery_loop"
		if cue.is_empty(): continue
		_add(groups,cue,Vector3(cell.x,.42,cell.y),camera,center,cell)
	# Count neither the area nor the number of tiles as extra loudness.
	# Nearby parts determine pan and intensity, but a large lake is still one bed.
	var changed:bool=sim.get_instance_id()!=_map_id or sim.fog_enabled!=_fog or sim.cells!=_terrain or (sim.fog_enabled and sim.revealed!=_known)
	if changed:
		_map_id=sim.get_instance_id()
		_fog=sim.fog_enabled
		_terrain=sim.cells.duplicate()
		_known=sim.revealed.duplicate() if _fog else {}
		_liquids.clear()
		for c in sim.cells:
			var kind:String=sim.cells[c]
			if kind in ["water","lava"] and (not _fog or sim.revealed.has(c)):
				_liquids[c]="cavern_water_loop" if kind=="water" else "cavern_lava_loop"
	var view:=[camera.get_camera_transform(),camera.global_position,camera.get_camera_projection(),center]
	if changed or view!=_view:
		_view=view
		_spatial.clear()
		for c in _liquids:_add(_spatial,_liquids[c],Vector3(c.x,.02,c.y),camera,center)
	for cue in _spatial:groups[cue]=_spatial[cue].duplicate()
	for cue in groups:
		var rec: Dictionary = groups[cue]
		rec.position = rec.sum / rec.weight
		var strength:float = rec.strongest
		if not cue.begins_with("cavern_"): strength = minf(1.0,strength + .1*maxf(0.0,rec.weight-strength))
		rec.level = TARGET_GAIN[cue] * strength
	return groups

func _add(groups:Dictionary,cue:String,point:Vector3,camera:Camera3D,center:Vector2,site:=Vector2i(-1,-1))->void:
	if not camera.is_position_in_frustum(point):return
	var screen:=camera.unproject_position(point)
	var edge:=maxf(absf(screen.x-center.x)/center.x,absf(screen.y-center.y)/center.y)
	# Gradually fade a source at the edge; don't jump between a river's tiles.
	var weight:=1.0-smoothstep(.35,1.06,edge)
	weight*=lerpf(.30,1.0,1.0-smoothstep(8.0,27.0,camera.global_position.distance_to(point)))
	if weight<=.001:return
	if not groups.has(cue):groups[cue]={"sum":Vector2.ZERO,"weight":0.0,"strongest":0.0}
	var record:Dictionary=groups[cue]
	record.sum+=screen*weight
	record.weight+=weight
	record.strongest=maxf(record.strongest,weight)

	# Liquid beds deliberately remain aggregated as an area, unlike small
	# individual machines. Keep their cached records byte-for-byte unchanged.
	if site!=Vector2i(-1,-1):
		if not record.has("sites"):record.sites={}
		record.sites[site]={"position":screen,"weight":weight}

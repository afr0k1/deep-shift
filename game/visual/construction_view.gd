extends Node3D
## Foundations use the actual delivered ore, refined studs and energy crystals.
signal construction_cue(cue: String, cell: Vector2i)

const ART = preload("res://game/visual/construction_art.gd")
var material_factory := Callable()
var setdown_poses := Callable()
var _prior_hands := {}
var _settling: Dictionary = {}
var _barrier_time: Dictionary = {}
var _physical_barrier_time: Dictionary = {}
const BARRIER_DEPLOY_SECONDS:=.62
const BARRIER_SETDOWN_SECONDS:=.28
const BARRIER_RETIRE_SECONDS:=.44
var _retiring_barriers:Dictionary={}
const PAD_FIELD_SECONDS:=.94
const SETTLE_SECONDS := .17
var _art = ART.new()
var _nodes: Dictionary = {}
var _progress: Dictionary = {}
var _pulses: Dictionary = {}
var _sim_id := 0

func reset() -> void:
	for cell in _nodes.keys(): _clear(cell)
	for cell in _pulses.keys(): _drop_pulse(cell)
	for cell in _retiring_barriers.keys(): _drop_retiring_barriers(cell)
	_progress.clear()
	_prior_hands.clear()
	_settling.clear()
	_barrier_time.clear()
	_physical_barrier_time.clear()
	_sim_id = 0

func render(sim) -> void:
	var sim_id: int = sim.get_instance_id()
	var fresh_scene:=_sim_id!=sim_id
	if fresh_scene:
		reset()
		_sim_id = sim_id
	var sites: Dictionary = sim.construction_sites
	var clock:float=sim.elapsed_active_seconds()
	# Restore a site already on screen at its stable size; simulate only
	# the authoring of a new, truly designated visible site.
	for times in [_barrier_time,_physical_barrier_time]:
		for cell in times.keys():
			if not sites.has(cell):times.erase(cell)
	for cell in _pulses.keys():
		if not _shown(sim,cell):
			_drop_pulse(cell)
		elif _pulses[cell].has_meta("pad_start"):
			var field:MeshInstance3D=_pulses[cell]
			var phase:=clampf((clock-float(field.get_meta("pad_start")))/PAD_FIELD_SECONDS,0.,1.)
			if phase>=1. or sim.structures.get(cell,{}).get("kind","")!="teleport_pad":
				_drop_pulse(cell)
			else:
				field.material_override.set_shader_parameter("phase",phase)
	for cell in _nodes.keys():
		var shown := _shown(sim,cell)
		if not sites.has(cell):
			_settling.erase(cell)
			var before: Array = _progress[cell]
			var finished_here:=shown and _completed(sim,cell,before[0])
			if finished_here:_retire_barriers(cell,clock)
			_clear(cell)
			if finished_here:
				if before[0]=="teleport_pad":
					_drop_pulse(cell)
					var field:MeshInstance3D=_art.pad_arrival_floor()
					add_child(field)
					field.position=Vector3(cell.x,.094,cell.y)
					field.set_meta("pad_start",clock)
					_pulses[cell]=field
					construction_cue.emit("construction_complete",cell)
				else:
					_flash(cell,Vector3.ZERO,true,"construction_complete",before[0] in ["power_station","support_station"])
		elif not shown:
			_settling.erase(cell)
			_clear(cell)
			_drop_pulse(cell)
	for cell in sites:
		if not _shown(sim,cell): continue
		var info: Dictionary = sites[cell]
		var step: Array = [info.kind, info.delivered, info.total, int(info.get("ore",-1)),int(info.get("studs",0)), info.get("pad_facing",info.get("dock_facing",Vector2i.ZERO)),int(info.get("barriers_placed",-1))]
		var before: Array = _progress.get(cell,[])
		if before == step: continue
		var new_deposit: bool = not before.is_empty() and before[0]==step[0] and int(before[1])<int(step[1])
		_clear(cell)
		var frame: Node3D = _art.equipment_drop_marker() if info.get("portable_fence",false) else _art.site(info.kind, info.delivered, info.total,step[3],step[4],material_factory)
		add_child(frame)
		frame.position = Vector3(cell.x,0.025,cell.y)
		var pad_facing:Vector2i=step[5]
		if pad_facing!=Vector2i.ZERO:frame.rotation.y=atan2(float(pad_facing.x),float(pad_facing.y))
		_nodes[cell] = frame
		_progress[cell] = step
		if int(step[6])>=0:
			if not _physical_barrier_time.has(cell):_physical_barrier_time[cell]={}
			var phases:Dictionary=_physical_barrier_time[cell]
			var hands:Array=_released_by_material(sim,cell).get("barrier",[]) if not before.is_empty() and int(before[6])<int(step[6]) else []
			for i in 2:
				var barrier:=frame.get_node_or_null("BarrierLeft" if i==0 else "BarrierRight") as Node3D
				if barrier==null:continue
				barrier.visible=i<int(step[6])
				if barrier.visible:
					# Save the authored destination even if a concurrent deposit rebuilds the frame.
					barrier.set_meta("placed_transform",barrier.transform)
					if not phases.has(i):
						var just_placed:=not before.is_empty() and int(before[6])<=i
						phases[i]={"start":clock if just_placed else clock-BARRIER_DEPLOY_SECONDS,
							"hand":hands.pop_front() if just_placed and not hands.is_empty() else null}
		elif not info.get("portable_fence",false) and not _barrier_time.has(cell):
			_barrier_time[cell]=clock if not fresh_scene and int(step[1])==0 else clock-BARRIER_DEPLOY_SECONDS
		if new_deposit:
			var release:=_released_by_material(sim,cell)
			for index in range(int(before[1])+1,int(step[1])+1):
				var ore:=int(step[3])
				var studs:=int(step[4])
				var kind:="ore" if ore<0 or index<=ore else ("stud" if index<=ore+studs else "crystal")
				var slot:=index if kind=="ore" else index-ore-(studs if kind=="crystal" else 0)
				var unit:=frame.get_node_or_null("Delivered/%s%d" % [kind.capitalize(),slot]) as Node3D
				var origins:Array=release.get(kind,[])
				var origin:Variant=origins.pop_front() if not origins.is_empty() else null
				if unit!=null:
					_settle(cell,unit,origin,sim.elapsed_active_seconds())
			# Preserve one cue per visible update, including grouped ore above the
			# mesh cap; authoritative delivery audio is emitted by the sim.
			if frame.has_meta("last_deposit"):
				var last:Node3D=frame.get_meta("last_deposit")
				_flash(cell,last.global_position-Vector3(cell.x,.025,cell.y),false,"construction_"+str(last.get_meta("construction_material","ore")))
	for cell in _barrier_time:
		if not _nodes.has(cell):continue
		var frame:Node3D=_nodes[cell]
		var phase:=clampf((clock-float(_barrier_time[cell]))/BARRIER_DEPLOY_SECONDS,0.,1.)
		for name in ["BarrierLeft","BarrierRight"]:
			var rail:=frame.get_node_or_null(name) as Node3D
			if rail!=null:ART.pose_barrier(rail,phase)
	for cell in _physical_barrier_time:
		if not _nodes.has(cell):continue
		var frame:Node3D=_nodes[cell]
		var phases:Dictionary=_physical_barrier_time[cell]
		for i in phases:
			var barrier:=frame.get_node_or_null("BarrierLeft" if i==0 else "BarrierRight") as Node3D
			if barrier==null or not barrier.visible:continue
			var entry:Dictionary=phases[i]
			var age:=maxf(0.,clock-float(entry.start))
			var finish:Transform3D=barrier.get_meta("placed_transform")
			if entry.hand is Transform3D:
				# Set the feet down at the actual last grip before extending the beam.
				var blend:=smoothstep(0.,BARRIER_SETDOWN_SECONDS,age)
				var start:Transform3D=frame.global_transform.affine_inverse()*entry.hand
				barrier.transform=start.interpolate_with(finish,blend) if blend<1. else finish
				ART.pose_barrier(barrier,(age-BARRIER_SETDOWN_SECONDS)/(BARRIER_DEPLOY_SECONDS-BARRIER_SETDOWN_SECONDS))
			else:
				barrier.transform=finish
				ART.pose_barrier(barrier,age/BARRIER_DEPLOY_SECONDS)
	_sync_retiring_barriers(sim,clock)
	_sync_settling(clock)
	_prior_hands = setdown_poses.call(sim) if setdown_poses.is_valid() else {}

func _released_by_material(sim,cell:Vector2i)->Dictionary:
	var release:Dictionary={}
	for i in _prior_hands:
		if i>=sim.workers.size() or _prior_hands[i][0]!=cell:continue
		var worker:Dictionary=sim.workers[i]
		if not worker.cargo.is_empty():continue
		var kind:String=_prior_hands[i][1]
		if not release.has(kind):release[kind]=[]
		release[kind].append(_prior_hands[i][2])
	return release

func _retire_barriers(cell:Vector2i,clock:float)->void:
	_drop_retiring_barriers(cell)
	var frame:Node3D=_nodes[cell]
	var rails:Array[Dictionary]=[]
	for name in ["BarrierLeft","BarrierRight"]:
		var rail:=frame.get_node_or_null(name) as Node3D
		if rail==null or not rail.visible:continue
		var basis:=rail.global_basis
		var p:=rail.global_position
		var center:=frame.global_position
		var away:=Vector3(p.x-center.x,0,p.z-center.z).normalized()
		rail.reparent(self,true)
		var palette:=ART.barrier_fade_materials(rail)
		rails.append({"node":rail,"p":p,"basis":basis,"away":away,"palette":palette})
	if not rails.is_empty():_retiring_barriers[cell]={"start":clock,"rails":rails}

func _sync_retiring_barriers(sim,clock:float)->void:
	for cell in _retiring_barriers.keys():
		var retirement:Dictionary=_retiring_barriers[cell]
		var phase:=clampf((clock-float(retirement.start))/BARRIER_RETIRE_SECONDS,0.,1.)
		if phase>=1. or sim.finished or sim.failed or not _shown(sim,cell) or sim.construction_sites.has(cell):
			_drop_retiring_barriers(cell)
			continue
		for part in retirement.rails:
			var rail:Node3D=part.node
			ART.pose_barrier(rail,1.-smoothstep(0.,.77,phase))
			var alpha:=1.-smoothstep(.21,1.,phase)
			rail.global_position=Vector3(part.p)+Vector3(part.away)*(.08*phase)-Vector3.UP*(.058*phase)
			rail.global_basis=Basis(part.basis).scaled(Vector3(1.,lerpf(1.,.55,phase),1.))
			for paint in part.palette:
				var color:Color=paint.color
				color.a*=alpha
				paint.material.albedo_color=color
				paint.material.emission_energy_multiplier=float(paint.emission)*alpha

func _drop_retiring_barriers(cell:Vector2i)->void:
	if not _retiring_barriers.has(cell):return
	var retirement:Dictionary=_retiring_barriers[cell]
	_retiring_barriers.erase(cell)
	for part in retirement.rails:
		var old:Node3D=part.node
		old.hide()
		old.queue_free()

func _shown(sim, cell: Vector2i) -> bool:
	return not sim.fog_enabled or sim.revealed.has(cell)

func _completed(sim, cell: Vector2i, kind: String) -> bool:
	if kind=="road": return sim.roads.has(cell)
	return sim.structures.get(cell,{}).get("kind","")==kind

func _settle(cell:Vector2i,unit:Node3D,origin:Variant,clock:float)->void:
	var to:=unit.transform
	var start:=to.translated(Vector3.UP*.136)
	if origin is Transform3D:
		start=unit.get_parent().global_transform.affine_inverse()*origin
	if not _settling.has(cell):_settling[cell]={}
	_settling[cell][unit.name]={"from":start,"to":to,"start":clock,"hand":origin is Transform3D}

func _sync_settling(clock:float)->void:
	for cell in _settling.keys():
		var frame:Node3D=_nodes.get(cell)
		if frame==null:
			_settling.erase(cell)
			continue
		var motions:Dictionary=_settling[cell]
		for slot in motions.keys():
			var entry:Dictionary=motions[slot]
			var unit:=frame.get_node_or_null("Delivered/"+str(slot)) as Node3D
			if unit==null:
				motions.erase(slot)
				continue
			var phase:=clampf((clock-float(entry.start))/SETTLE_SECONDS,0.,1.)
			var start:Transform3D=entry.from
			var finish:Transform3D=entry.to
			unit.transform=start.interpolate_with(finish,smoothstep(0.,1.,phase))
			if phase>=1.:motions.erase(slot)
		if motions.is_empty():_settling.erase(cell)

func _flash(cell: Vector2i, at: Vector3, complete: bool, cue: String, portal := false) -> void:
	_drop_pulse(cell)
	var flash: MeshInstance3D = _art.spark(complete,portal)
	add_child(flash)
	flash.position = Vector3(cell.x,.028,cell.y)+at
	_pulses[cell] = flash
	var tween := flash.create_tween().set_parallel(true)
	if portal:
		flash.scale=Vector3.ONE*.99
		tween.tween_property(flash,"scale",Vector3(1.12,1.,1.12),.43).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif complete:
		flash.scale = Vector3(.82,.48,.82)
		tween.tween_property(flash,"scale",Vector3(1.05,1.52,1.05),.37).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(flash,"position:y",flash.position.y+.31,.43)
	else:
		flash.scale = Vector3.ONE*.74
		tween.tween_property(flash,"scale",Vector3.ONE*1.6,.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(flash,"position:y",flash.position.y+.10,.24)
	tween.chain().tween_callback(_finish_pulse.bind(cell,flash))
	construction_cue.emit(cue,cell)

func _finish_pulse(cell: Vector2i, node: Node3D) -> void:
	if _pulses.get(cell) == node: _drop_pulse(cell)

func _drop_pulse(cell: Vector2i) -> void:
	if not _pulses.has(cell): return
	var old: Node3D = _pulses[cell]
	_pulses.erase(cell)
	old.hide()
	old.queue_free()

func _clear(cell: Vector2i) -> void:
	if not _nodes.has(cell): return
	var old: Node3D = _nodes[cell]
	old.hide()
	old.queue_free()
	_nodes.erase(cell)
	_progress.erase(cell)

extends SceneTree
## The actual Oresome! mine, refinery, construction queue, rendered load and continue UI.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
var _cold_min:=INF
var _cold_peak:=0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	var args:=OS.get_cmdline_user_args()
	if "cold-read" in args:
		await process_frame;game.set_process(false)
		var button:Button=game.menu._continue_button
		assert(button.is_visible_in_tree() and not button.disabled)
		var motion:=InputEventMouseMotion.new();motion.position=button.get_global_rect().get_center();root.push_input(motion,true)
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=motion.position;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
		await process_frame;game.set_process(false)
		var center:=Vector2i(3,7)
		assert(game.current_id=="m18" and game.sim.construction_sites.has(center))
		var count:=_check_cold_spacing(game,center)
		if count<0:return
		assert(count>=2,"saved active construction encounter must contain actual workers")
		var before:Dictionary=game.sim.construction_sites[center].duplicate(true)
		var previous_ticks:int=game.sim.elapsed_ticks
		game.world.animation_paused=true
		var poses:Array=game.world.miners.map(func(m):return m.transform)
		game.world.render(game.sim,0.)
		assert(game.world.miners.map(func(m):return m.transform)==poses,"no pause drift in cold construction layout")
		game.world.animation_paused=false
		for frame in 1300:
			game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.);game.construction.render(game.sim)
			if game.sim.structures.get(center,{}).get("powered",false):break
			if _check_cold_spacing(game,center)<0:return
		assert(game.sim.structures.get(center,{}).get("powered",false) and not game.sim.construction_sites.has(center) and game.sim.elapsed_ticks>previous_ticks)
		assert(not game.sim.workers.any(func(w):return w.supply_site==center),"construction delivered exactly once")
		print("CREW_CONSTRUCTION_COLD_OK occupants=",count," peak=",_cold_peak," min=",_cold_min," actual delivered before=",before.delivered," then completed")
		quit();return
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var support := Vector2i(1,6)
	var gap := Vector2i(2,8)
	var refinery := Vector2i(2,9)
	var rear := refinery+Vector2i.DOWN
	var center := Vector2i(3,7)
	var apron := center+Vector2i.RIGHT
	_act(game,"dig",gap)
	_tick(game,200)
	_act(game,"road",gap)
	assert(game.sim.structures[support].powered)
	_act(game,"dig",Vector2i(5,8))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:
		_act(game,"dig",c)
	_tick(game,450)
	_act(game,"upgrade",support)
	game.hud.select_mode("ore_refinery")
	assert(game.hud._refinery_orientation_active)
	assert(game._dock_facing==Vector2i.RIGHT)
	for rotation in 3: game.hud._dock_heading_button.pressed.emit()
	assert(game._dock_facing==Vector2i.UP)
	var raw_before:int=game.sim.ore
	var ec_before:int=game.sim.crystals
	_act(game,"ore_refinery",refinery)
	assert(game.sim.structures.get(refinery,{}).get("powered",false))
	if "workshop-budget" in args:assert(game.sim.ore==raw_before-20 and game.sim.crystals==ec_before-3 and game.sim.studs==0)
	_act(game,"dig",refinery)
	for goal in [1,2,3]:
		game.hud._refinery_action.pressed.emit()
		assert(_until(game,func(): return game.sim.studs == goal,1500),"not enough ore to finish refining: %s" % game.sim.message)
	if "workshop-budget" in args:
		print("THREE_BLOCK_BUDGET ore=",game.sim.ore," EC=",game.sim.crystals," roads=",game.sim.roads)
		assert(game.sim.studs==3 and game.sim.ore<20 and game.sim.crystals>=3)
		# The workshop crane needs a powered road. The western refinery uses the other branch.
		_act(game,"road",Vector2i(3,7))
		assert(game.sim.roads.get(Vector2i(3,7),false),game.sim.message)
		var workshop:=Vector2i(4,7)
		game.hud.select_mode("upgrade_station")
		while game._dock_facing!=Vector2i.LEFT: game.hud._dock_heading_button.pressed.emit()
		print("WORKSHOP_PREVIEW terms=",game.sim._construction_terms(workshop,"upgrade_station",Vector2i.LEFT))
		_act(game,"upgrade_station",workshop)
		assert(not game.sim.structures.has(workshop) and not game.sim.construction_sites.has(workshop) and game.sim.studs==3)
		if game.sim.resource_priority.get("field_stud_refinery",false):
			game.hud.select_mode("ore_refinery")
			while game._dock_facing!=Vector2i.LEFT:game.hud._dock_heading_button.pressed.emit()
			_act(game,"ore_refinery",workshop)
			assert(game.sim.message.contains("4 блока") and not game.sim.construction_sites.has(workshop) and not game.sim.structures.has(workshop))
			assert(game.sim.studs==3 and game.sim.crystals==5 and game.sim.ore==0)
			print("REFINED_REFINERY_THREE_REJECTED after genuine first 20-ore refinery and three casts")
		if "super-prepare" in args:
			game.hud.save_requested.emit();assert(Save.read_slot().state.studs==3 and game.sim.ore==0 and game.sim.crystals==5)
			print("SUPER_THREE_BLOCK_PREP_OK first paid refinery and three completed casts");quit();return
		if game.sim.ore<5:
			for seam in [Vector2i(5,6), Vector2i(7,6), Vector2i(7,8), Vector2i(8,8), Vector2i(1,3), Vector2i(11,10)]:
				if game.sim.revealed.has(seam) and game.sim.cells.get(seam)=="ore": _act(game,"dig",seam)
			assert(_until(game,func():return game.sim.ore>=5,2100),"extra real ore not collected")
		_act(game,"dig",refinery)
		game.hud._refinery_action.pressed.emit()
		assert(_until(game,func(): return game.sim.studs==4,1500),"fourth refinery batch must finish")
		assert(game.sim.ore<20 and game.sim.crystals>=3)
		game.hud.save_requested.emit()
		assert(Save.read_slot().get("mission_id")=="m18")
		print("WORKSHOP_FOUR_BUDGET_OK actual ore=",game.sim.ore," ec=",game.sim.crystals," studs=",game.sim.studs," workshop=",workshop," terms=",game.sim._construction_terms(workshop,"upgrade_station",Vector2i.LEFT))
		quit();return
	var initial_crystals: int = game.sim.crystals
	var initial_ore: int = game.sim.ore
	assert(initial_ore < 15 and initial_crystals >= 3, "need fallback; %s ore, %s crystals" % [initial_ore,initial_crystals])
	game.hud.select_mode("geological_center")
	game.hud._dock_heading_button.pressed.emit()
	assert(game._dock_facing==Vector2i.RIGHT)
	_act(game,"geological_center",center)
	var site: Dictionary = game.sim.construction_sites.get(center,{})
	assert(site.get("studs") == 3 and site.get("total") == 6 and site.get("ore") == 0, game.sim.message)
	assert(site.geo_facing==Vector2i.RIGHT and game.sim.geology_apron_owner(apron)==center)
	assert(game.sim.single_cell_placement_preview(apron,"road").role=="invalid")
	game.world.render(game.sim)
	assert(game.world._geology_sites.has(center))
	assert(game.sim.studs == 0 and game.sim.crystals == initial_crystals-3)
	var hand := func(w): return w.state == "supply_deliver" and w.cargo == "stud"
	assert(_until(game,func(): return game.sim.workers.any(hand),250))
	game.world.render(game.sim)
	assert(game.world.miners.any(func(m): return m.has_node("StudCargo") and m.get_node("StudCargo").visible))
	var checkpoint := Save.capture("m18",game.sim)
	assert(checkpoint.version==Save.REFINERY_FOOTPRINT_VERSION)
	var invalid_facing:=checkpoint.duplicate(true)
	invalid_facing.state.construction_sites[center].geo_facing=Vector2i(1,1)
	assert(Save._write_data(invalid_facing,"user://bad_site.rrs")==ERR_INVALID_DATA)
	var overlap:=checkpoint.duplicate(true)
	overlap.state.roads[apron]=false
	assert(Save._write_data(overlap,"user://bad_site.rrs")==ERR_INVALID_DATA)
	var bad := checkpoint.duplicate(true)
	bad.state.construction_sites[center].studs = 2
	assert(Save._write_data(bad,"user://bad_site.rrs") == ERR_INVALID_DATA)
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m18")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.workers.any(hand) and game.sim.geology_apron_owner(apron)==center)
	# Cancel during a delivery: only the reserved cost returns and even a second attempt cannot refund twice.
	_act(game,"geological_center",apron)
	assert(game.sim.geology_apron_owner(apron)==apron)
	assert(not game.sim.construction_sites.has(center) and not game.sim.workers.any(hand))
	assert(game.sim.studs == 3 and game.sim.crystals == initial_crystals and game.sim.ore == initial_ore)
	_act(game,"geological_center",center)
	var handoffs := {}
	var made_room:=false
	var smallest_spacing:=INF
	for frame in 1300:
		game.sim.advance(1./30.);game._update_fog()
		game.world.render(game.sim,1./30.);game.construction.render(game.sim)
		var stationed:Array=[]
		for i in game.sim.workers.size():
			var w:Dictionary=game.sim.workers[i]
			if w.cell==center and game.world._construction_spots.get(center,{}).has(i):
				stationed.append(i)
		for i in stationed.size():
			for j in range(i+1,stationed.size()):
				var a:Vector3=game.world.miners[stationed[i]].position
				var b:Vector3=game.world.miners[stationed[j]].position
				var separation:=Vector2(a.x-b.x,a.z-b.z).length()
				smallest_spacing=minf(smallest_spacing,separation)
				if separation<.35:
					print("SITE_SPACING_DIAG tick=",game.sim.elapsed_ticks," site=",game.sim.construction_sites.get(center,{})," slots=",game.world._construction_spots[center]," workers=",stationed.map(func(k):
						var w:Dictionary=game.sim.workers[k];return [k,w.state,w.cell,w.pos,w.path.slice(0,2),game.world.miners[k].position,w.cargo,w.supply_site]))
				assert(separation>=.35,"workers sharing a simulation cell must have distinct physical poses")
				made_room=true
		var centered:=_check_cold_spacing(game,center)
		if centered<0:return
		if "cold-write" in args and centered>=2 and game.sim.workers.any(func(w):return w.cell==center and w.state=="idle") and game.sim.workers.any(func(w):return w.cell==center and w.state=="supply_deliver" and w.path.is_empty() and not w.cargo.is_empty()):
			game.hud.save_requested.emit()
			assert(Save.read_slot().state.construction_sites.has(center))
			print("CREW_CONSTRUCTION_ENCOUNTER_SAVED occupants=",centered," delivered=",game.sim.construction_sites[center].delivered)
			quit();return
		for slot in game.construction._settling.get(center,{}):
			var record:Dictionary=game.construction._settling[center][slot]
			if not record.hand:continue
			var kind: String = "stud" if str(slot).begins_with("Stud") else "crystal"
			if handoffs.has(kind):continue
			var unit:Node3D=game.construction._nodes[center].get_node("Delivered/"+str(slot))
			assert(unit.transform.is_equal_approx(record.from),"actual cargo starts at the last hand transform")
			handoffs[kind]=true
			var held:=unit.transform
			game.construction.render(game.sim)
			assert(unit.transform.is_equal_approx(held),"no animation advance if simulation clock is paused")
			if kind=="crystal" and DisplayServer.get_name()!="headless":
				root.size=Vector2i(1280,720)
				game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
				var target:=Vector3(center.x,.34,center.y)
				game.world.cam.position=target+Vector3(1.7,2.1,2.0);game.world.cam.look_at(target);game.world.refresh_cutaway()
				await process_frame;await RenderingServer.frame_post_draw
				var captures:=OS.get_cmdline_user_args()
				if captures.size()>0 and captures[-1].ends_with(".png"):
					assert(root.get_texture().get_image().save_png(captures[-1])==OK)
		if game.sim.structures.get(center,{}).get("powered",false):break
	assert(handoffs.has("stud") and handoffs.has("crystal"),"both actual cargo kinds used their real hand poses")
	assert(made_room,"two real carriers reached the same construction cell")
	print("CREW_CONSTRUCTION_SPACING_OK min separation ",smallest_spacing," tiles")
	assert(game.sim.structures.get(center,{}).get("powered",false))
	assert(not game.construction._settling.has(center))
	print("CONSTRUCTION_MATERIAL_HANDOFF_OK actual refined studs and crystal placement, same-clock pause and completion")
	assert(game.sim.studs == 0 and game.sim.ore == initial_ore and game.sim.crystals == initial_crystals-3)
	assert(game.sim.geology_radius(center) == 4 and not game.sim.finished)
	game.world.render(game.sim)
	assert(not game.world._geology_sites.has(center) and game.sim.geology_apron_owner(apron)==center)
	assert(game.world.buildings[center].node.has_node("SurveyFoundation"))
	print("GEOLOGY_BLOCK_CONSTRUCTION_OK: refine 3 blocks, reserve both cells, physical delivery, validated save, cancel via apron, rebuild and scan")
	quit(0)

func _check_cold_spacing(game,center:Vector2i)->int:
	var occupants:Array=[]
	for i in game.sim.workers.size():
		var w:Dictionary=game.sim.workers[i]
		if w.vehicle.is_empty() and w.cell==center and Vector2(w.pos).distance_to(Vector2(center))<.10:
			if w.state=="idle" or w.supply_site==center:occupants.append(i)
	_cold_peak=maxi(_cold_peak,occupants.size())
	for i in occupants.size():
		var a:Node3D=game.world.miners[occupants[i]]
		if a.has_meta("depot_berth"):
			push_error("construction at its own center must not retain depot pose");quit(1);return -1
		for j in range(i+1,occupants.size()):
			var b:Node3D=game.world.miners[occupants[j]]
			var separation:=Vector2(a.position.x-b.position.x,a.position.z-b.position.z).length()
			_cold_min=minf(_cold_min,separation)
			if separation<.35:
				push_error("actual adjacent site crew cold spacing %s, %s"%[occupants,separation]);quit(1);return -1
	return occupants.size()

func _act(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _until(game, predicate: Callable, frames: int) -> bool:
	for i in frames:
		if predicate.call(): return true
		_tick(game,1)
	return predicate.call()

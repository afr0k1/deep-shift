extends SceneTree
## Close the real t03 dependency chain, including Save/Continue during supply.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(Save.SLOT):
		push_error("Run this save/continue test with an isolated user data directory.")
		quit(1)
		return
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t03")
	game.set_process(false)
	var base: Vector2i = game.sim.base
	var road := Vector2i(3,3)
	var pad := Vector2i(4,3)
	var plant := Vector2i(5,3)
	assert(game.sim.classic_power and game.sim.staged_build and game.sim.ore == 37)
	var legacy := Save.capture("t03",game.sim)
	legacy.version=Save.VERSION
	legacy.state.erase("classic_building_return")
	legacy.state.collect_piles=false
	legacy.state.classic_power = false
	legacy.state.require_building = "teleport_pad"
	legacy.state.allowed_modes = []
	legacy.state.ore = 5
	assert(game._restore_mission_slot(legacy) and not game.sim.classic_power)
	assert(game.hud._objective.text == "Постройте энергопуть, электростанцию и подключённую телеплощадку.")
	game.hud.menu_requested.emit()
	var fixture := "res://tests/fixtures/pre_power_upgrade_t03_v31.rrs"
	var old := Save.read_slot(fixture)
	assert(old.version == 31 and old.mission_id == "t03" and old.state.require_building == "teleport_pad")
	var old_file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	assert(old_file != null)
	old_file.store_buffer(FileAccess.get_file_as_bytes(fixture))
	old_file.close()
	game.menu.continue_requested.emit()
	assert(game.sim.construction_sites.has(plant) and game.sim.ore == 0 and not game.sim.finished)
	assert(_to(game,func(): return game.sim.finished,220.0))
	assert(game.sim.structures[plant].level == 1 and game.sim.structures[pad].powered)
	print("T03_GENUINE_V145_PLANT_FOUNDATION_CONTINUE_OK")
	game.hud.menu_requested.emit()
	Save.delete_slot()
	game.menu.mission_selected.emit("t03")
	_order(game,"power_station",road)
	assert(game.sim.construction_sites.is_empty(), "plant cannot be placed before a pad upgrade")
	_order(game,"road",road)
	assert(_to(game,func(): return game.sim.roads.get(road,false),30.0))
	_order(game,"teleport_pad",pad)
	assert(not game.sim.construction_sites.has(pad), "pad requires the Tool Store upgrade even if the road exists")
	_order(game,"upgrade",base)
	_order(game,"teleport_pad",pad)
	assert(game.sim.construction_sites.get(pad,{}).get("total") == 8)
	assert(game.sim.construction_sites[pad].barriers_placed==0)
	game.construction.render(game.sim)
	assert(not game.construction._nodes[pad].get_node("BarrierLeft").visible)
	var stock:=Vector2i(game.sim.ore,game.sim.crystals)
	assert(_to(game,func():return game.sim.workers.any(func(w):return w.supply_site==pad and w.cargo=="barrier"),45.))
	game.world.render(game.sim,.05)
	assert(game.world.miners.any(func(m):return m.has_node("BarrierCargo") and m.get_node("BarrierCargo").visible))
	game.hud.save_requested.emit()
	var carrying:=Save.read_slot()
	assert(carrying.state.workers.any(func(w):return w.cargo=="barrier") and carrying.state.construction_sites[pad].delivered==0)
	var invalid:=carrying.duplicate(true)
	invalid.state.construction_sites[pad].barriers_placed=3
	assert(not Save.restore(game.sim,invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.workers.any(func(w):return w.cargo=="barrier"))
	assert(_to(game,func():return game.sim.construction_sites[pad].barriers_placed==1,45.))
	game.world.render(game.sim,.05);game.construction.render(game.sim)
	assert(game.sim.construction_sites[pad].delivered==0 and Vector2i(game.sim.ore,game.sim.crystals)==stock)
	assert(game.construction._nodes[pad].get_node("BarrierLeft").visible and not game.construction._nodes[pad].get_node("BarrierRight").visible)
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(1280,720)
		# Let the first physical rail open partway while the second carrier
		# is still on his original route. No playback-only cargo is added.
		for frame in 8:
			game.sim.advance(1./30.);game._update_fog()
			game.world.render(game.sim,1./30.);game.construction.render(game.sim)
		assert(game.sim.construction_sites[pad].barriers_placed==1)
		game.hud.render(game.sim)
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		var center:=Vector3(pad.x,.33,pad.y)
		game.world.cam.position=center+Vector3(1.7,2.4,2.2);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(_to(game,func():return game.sim.construction_sites[pad].barriers_placed==2,45.))
	assert(game.sim.construction_sites[pad].delivered==0 and Vector2i(game.sim.ore,game.sim.crystals)==stock)
	print("T03_ACTUAL_BARRIER_DELIVERY_OK stored cargo, one then two posts, raw materials gated, no added cost")

	assert(_to(game,func(): return int(game.sim.construction_sites.get(pad, {}).get("delivered",0)) >= 2,45.0))
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.construction_sites[pad].delivered >= 2)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.construction_sites[pad].delivered >= 2 and not game.sim.finished)
	assert(_to(game,func(): return game.sim.structures.has(pad),100.0))
	assert(not game.sim.structures[pad].powered and not game.sim.finished)
	_order(game,"power_station",plant)
	assert(not game.sim.construction_sites.has(plant))
	_order(game,"upgrade",pad)
	_order(game,"power_station",plant)
	assert(game.sim.construction_sites.get(plant,{}).get("total") == 14 and not game.sim.finished)
	game.world.render(game.sim,.05);game.construction.render(game.sim)
	assert(game.world._prior_assembly_sites.get(plant)=="power_station")
	assert(_to(game,func(): return game.sim.structures.get(plant,{}).get("powered",false),220.0))
	game.world.render(game.sim,.05);game.construction.render(game.sim)
	var job:Dictionary=game.world._assembly_jobs.get(plant,{})
	assert(job.get("kind")=="power_station" and not job.model.visible)
	var phase:Node3D=job.node
	var crown:Node3D=phase.find_child("Crown",true,false)
	var coil:Node3D=phase.find_child("Coil",true,false)
	assert(not crown.visible and not coil.visible)
	var final_bounds:AABB=game.world._local_mesh_bounds(job.model,job.model.transform)
	game.world.BUILDING_ASSEMBLY.pose(phase,1.22)
	var assembled:AABB=game.world._local_mesh_bounds(phase,phase.transform)
	assert(assembled.position.distance_to(final_bounds.position)<.001 and assembled.size.distance_to(final_bounds.size)<.001)
	game.world.BUILDING_ASSEMBLY.pose(phase,0.)
	for frame in 34:
		game.sim.advance(1./30.);game._update_fog()
		game.world.render(game.sim,1./30.);game.construction.render(game.sim)
	assert(crown.visible and crown.position.y>.22 and is_zero_approx(coil.position.y))
	var frozen:=crown.position
	game.world.animation_paused=true
	game.world.render(game.sim,.05)
	assert(crown.position.is_equal_approx(frozen))
	game.world.animation_paused=false
	if DisplayServer.get_name()!="headless":
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		game.hud.render(game.sim)
		var center:=Vector3(plant.x,1.47,plant.y)
		game.world.cam.position=center+Vector3(2.0,2.65,2.3);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-Power.png")==OK)
	game.sim.advance(.5);game.world.render(game.sim,.05)
	assert(not game.world._assembly_jobs.has(plant) and job.model.visible)
	print("T03_POWER_ASSEMBLY_OK actual compact plant, settled exact bounds, pause and powered final state")
	assert(game.sim.structures[pad].powered and game.sim.structures[plant].level == 1)
	assert(not game.sim.finished and game.sim.ore == 5 and game.sim.crystals == 0)
	game._sync_structure_inspection()
	assert(game.hud._objective.text == "Улучшите электростанцию (7 → щелчок по зданию).")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.structures[plant].level == 1 and game.sim.ore == 5 and not game.sim.finished)
	game._sync_structure_inspection()
	assert(game.hud._objective.text == "Улучшите электростанцию (7 → щелчок по зданию).")
	game.world.render(game.sim)
	var old_deck_bounds: AABB = game.world.buildings[plant].bounds
	assert(game.world.buildings[plant].node.find_child("TierIIRegulator",true,false) == null)
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--screenshot" and DisplayServer.get_name() != "headless":
		game.world.render(game.sim)
		game.world.focus_cell(pad,6.0)
		game.hud.render(game.sim)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[1]) == OK)
	_order(game,"upgrade",plant)
	game._process(0.0)
	assert(game.sim.finished and game.hud._victory.visible and game.sim.structures[plant].level == 2)
	assert(game.sim.structures[pad].powered and game.sim.ore == 0 and game.sim.crystals == 0)
	assert(game.hud._objective.text == "Электростанция улучшена.")
	assert(game.world.buildings[plant].bounds == old_deck_bounds)
	assert(game.world.buildings[plant].node.find_child("TierIIRegulator",true,false) != null)
	if args.size() == 2 and args[0] == "--screenshot" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[1].get_basename() + "-complete.png") == OK)
	Save.delete_slot()
	print("T03_CLASSIC_CONSTRUCTION_FRONTEND_OK: both genuine predicates, physical deliveries and final upgrade after Continue")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _to(game, condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds / 0.1):
		if condition.call(): return true
		game.sim.advance(0.1)
		if i % 3 == 0: game._update_fog()
	game._update_fog()
	return condition.call()

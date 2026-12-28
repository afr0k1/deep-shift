extends SceneTree
# Original briefing: a physically larger team consumes air faster.
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Depot := Vector2i(2,3)
const Station := Vector2i(1,3)
const Support := Vector2i(1,2)
var game

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01","m02","m11","m17","m19","m20"]
	game.menu.mission_selected.emit("m04")
	var write_legacy := OS.get_environment("RR_WRITE_PRE_M04")
	assert(game.current_id=="m04" and game.sim.workers.size()==2 and game.sim.oxygen_remaining==85.0 and game.sim.oxygen_rate()==-1.0)
	act("dig",Depot)
	if not write_legacy.is_empty():
		assert(not game.sim.staged_build)
		var write_v130 := "--write-v130" in OS.get_cmdline_user_args()
		assert(game.sim.reinforcements_enabled==write_v130 and game.sim.oxygen_economy==write_v130 and game.hud._reinforcement_button.visible==write_v130)
		if write_v130:
			game.hud._reinforcement_button.pressed.emit()
			step(1.2)
			assert(game.sim.workers.size()==3 and game.sim.oxygen_rate()==-1.5)
		step(4.0)
		act("power_station",Station)
		assert(game.sim.structures[Station].powered and not game.sim.finished)
		game.hud.save_requested.emit()
		assert(Save.read_slot().version==31 and Save.read_slot().state.reinforcements_enabled==write_v130)
		assert(FileAccess.open(write_legacy,FileAccess.WRITE).store_buffer(FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(Save.SLOT))))
		print("M04_GENUINE_BASE_V31_WRITTEN")
		quit()
		return
	assert(game.sim.reinforcements_enabled and game.sim.oxygen_economy and game.hud._reinforcement_button.visible)
	assert(game.hud._oxygen.text.contains("01:25"))
	if "--expire" in OS.get_cmdline_user_args():
		step(84.9)
		assert(game.sim.oxygen_remaining>0 and not game.sim.failed)
		step(0.1)
		assert(game.sim.oxygen_remaining==0.0 and game.sim.failed and not game.sim.finished)
		print("M04_EXACT_85_SECONDS_WITH_TWO")
		quit()
		return
	var late_exercise := "--late-recruit" in OS.get_cmdline_user_args()
	var inspection_time := 24.0 if late_exercise else 10.0
	var observe_after_arrival := 10.0 if late_exercise else 3.0
	step(inspection_time)
	assert(is_equal_approx(game.sim.oxygen_remaining,85.0-inspection_time) and not game.sim.finished)
	var recruit := "--no-recruit" not in OS.get_cmdline_user_args()
	if recruit:
		assert(game.hud._reinforcement_button.visible and not game.hud._reinforcement_button.disabled)
		game.hud._reinforcement_button.pressed.emit()
		assert(game.sim.pending_reinforcement.cell==Depot and game.sim.workers.size()==2 and game.sim.oxygen_rate()==-1.0)
		step(1.0)
		assert(game.sim.workers.size()==2 and is_equal_approx(game.sim.oxygen_remaining,84.0-inspection_time))
		step(0.2)
		assert(game.sim.pending_reinforcement.is_empty() and game.sim.workers.size()==3 and game.sim.oxygen_rate()==-1.5)
		assert(is_equal_approx(game.sim.oxygen_remaining,83.8-inspection_time))
		step(observe_after_arrival)
		var air_after_arrival := 83.8-inspection_time-1.5*observe_after_arrival
		assert(is_equal_approx(game.sim.oxygen_remaining,air_after_arrival))
		game.hud.save_requested.emit()
		var saved := Save.read_checkpoint("m04")
		assert(saved.state.workers.size()==3 and saved.state.reinforcements_enabled and saved.state.oxygen_economy)
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.sim.workers.size()==3 and is_equal_approx(game.sim.oxygen_remaining,air_after_arrival) and game.sim.oxygen_rate()==-1.5)
	assert(game.sim.staged_build)
	act("power_station",Station)
	assert(game.sim.construction_sites.has(Station) and game.sim.construction_sites[Station].delivered==0)
	assert(not game.sim.structures.has(Station) and not game.sim.finished and not game.hud._victory.visible)
	assert(game.sim.ore==3 and game.sim.crystals==1)
	assert(until(func(): return game.sim.workers.any(func(w): return w.state=="supply_deliver" and w.supply_site==Station and w.cargo=="ore"),20))
	assert(until(func(): return game.sim.structures.get(Station,{}).get("powered",false),20))
	assert(not game.sim.finished and not game.hud._victory.visible)
	act("support_station",Support)
	assert(game.sim.construction_sites.has(Support) and game.sim.construction_sites[Support].delivered==0 and not game.sim.finished)
	assert(until(func():
		return game.sim.construction_sites.get(Support,{}).get("delivered",0)==1 and game.sim.workers.any(func(w): return w.state=="supply_deliver" and w.supply_site==Support and w.cargo=="ore")
	,20))
	assert(game.sim.oxygen_rate()==(-1.5 if recruit else -1.0))
	assert(not game.sim.structures.has(Support) and not game.hud._victory.visible)
	game.hud.save_requested.emit()
	var build_save := Save.read_checkpoint("m04")
	assert(build_save.state.staged_build and build_save.state.construction_sites[Support].delivered==1)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.construction_sites[Support].delivered==1 and not game.sim.structures.has(Support))
	assert(game.sim.workers.any(func(w): return w.state=="supply_deliver" and w.supply_site==Support and w.cargo=="ore"))
	assert(is_equal_approx(game.sim.oxygen_remaining,build_save.state.oxygen_remaining))
	if "--screenshot" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		var center := Vector3(1.65,0.0,2.7)
		game.world.cam.position = center + Vector3(2.2,6.6,4.0)
		game.world.cam.look_at(center)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])==OK)
	assert(until(func(): return game.sim.workers.any(func(w): return w.state=="supply_deliver" and w.supply_site==Support and w.cargo=="crystal"),20))
	assert(game.sim.construction_sites[Support].delivered==2 and not game.sim.finished)
	assert(until(func(): return game.sim.finished,20))
	assert(game.sim.structures[Support].powered and game.hud._victory.visible)
	print("M04_STAGED_MEASUREMENT recruit=",recruit,", air=",game.sim.oxygen_remaining,", t=",game.sim.elapsed_active_seconds(),", resources=",game.sim.ore,",",game.sim.crystals,", delivered=",game.sim.delivered_crystals)
	assert(game.sim.delivered_crystals==0 and game.sim.ore==1 and game.sim.crystals==0 and game.sim.oxygen_remaining>(5.0 if late_exercise else 30.0))
	print("M04_CREW_AIR_ROUTE_OK recruit=",recruit,", real air left=",game.sim.oxygen_remaining)
	var original_path := OS.get_environment("RR_READ_PRE_M04")
	if original_path.is_empty():
		original_path = "res://tests/fixtures/pre_crew_air_m04_v31.rrs"
	var old := Save.read_slot(original_path)
	assert(old.version==31 and old.mission_id=="m04" and not old.state.oxygen_economy and not old.state.reinforcements_enabled)
	assert(game._restore_mission_slot(old))
	act("dig",Depot)
	assert(not game.hud._reinforcement_button.visible and game.sim.workers.size()==2 and game.sim.oxygen_rate()==-1.0)
	var old_air: float=game.sim.oxygen_remaining
	step(3)
	assert(is_equal_approx(game.sim.oxygen_remaining,old_air-3) and not game.sim.finished)
	act("support_station",Support)
	game._process(0.0)
	assert(game.sim.finished and game.sim.delivered_crystals==0)
	print("M04_REAL_PRECHANGE_V31_CONTINUE_OK")
	var prior_v130 := OS.get_environment("RR_READ_PRE_STAGED_M04")
	if prior_v130.is_empty():
		prior_v130 = "res://tests/fixtures/pre_staged_m04_v31.rrs"
	var second_old := Save.read_slot(prior_v130)
	assert(second_old.version==31 and second_old.mission_id=="m04" and second_old.state.oxygen_economy and not second_old.state.staged_build)
	assert(game._restore_mission_slot(second_old))
	act("dig",Depot)
	assert(game.hud._reinforcement_button.visible and game.sim.workers.size()==3 and game.sim.oxygen_rate()==-1.5)
	act("support_station",Support)
	game._process(0.0)
	assert(game.sim.finished and game.sim.delivered_crystals==0 and game.sim.construction_sites.is_empty())
	print("M04_REAL_V130_IMMEDIATE_CONSTRUCTION_CONTINUE_OK")
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m21")
	assert(game.current_id=="m21" and game.sim.oxygen_economy and game.sim.workers.size()==7 and game.sim.oxygen_rate()==-1.0)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m19")
	assert(game.current_id=="m19" and not game.sim.oxygen_economy and game.sim.oxygen_rate()==-1.0)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m13")
	assert(game.current_id=="m13" and game.sim.reinforcements_enabled and game.sim.oxygen_economy and game.sim.oxygen_rate()==-1.0)
	act("dig",game.sim.base)
	assert(game.hud._reinforcement_button.visible)
	var previous_size: int=game.sim.workers.size()
	game.hud._reinforcement_button.pressed.emit()
	step(1.2)
	assert(game.sim.workers.size()==previous_size+1 and is_equal_approx(game.sim.oxygen_rate(),-1.2))
	print("M04_SCOPE_GUARDS_OK m21 general /7; m19 unchanged; m13 uses its own five-person baseline")
	quit()

func step(delta: float) -> void:
	game.sim.advance(delta)
	game._process(0.0)

func act(action: String, tile: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(tile)


func until(predicate: Callable, seconds: float) -> bool:
	for i in range(ceili(seconds*20)):
		game.sim.advance(0.05)
		if predicate.call():
			game._process(0.0)
			return true
	game._process(0.0)
	return predicate.call()

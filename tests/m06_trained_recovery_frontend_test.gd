extends SceneTree
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Approach := Vector2i(4,3)
const Barrier := Vector2i(7,3)
const Depot := Vector2i(2,3)
const Support := Vector2i(2,2)
const Rig := Vector2i(10,3)
var game

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01","m02"]
	game.menu.mission_selected.emit("m06")
	var fixture_path := OS.get_environment("RR_WRITE_PRE_M06")
	if not fixture_path.is_empty():
		assert(not game.sim.strict_driver and not game.sim.strict_explosives_training)
		open_approach()
		act("dynamite",Barrier)
		assert(until(func(): return game.sim.workers.any(func(w): return w.state == "recovery_return"),40))
		game.hud.save_requested.emit()
		assert(Save.read_slot().state.workers.any(func(w): return w.state == "recovery_return" and not w.get("driver",false)))
		assert(FileAccess.open(fixture_path,FileAccess.WRITE).store_buffer(FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(Save.SLOT))))
		print("M06_REAL_PRECHANGE_CHECKPOINT_WRITTEN")
		quit()
		return
	assert(game.current_id=="m06" and game.sim.strict_driver and game.sim.strict_explosives_training)
	assert(game.sim.ore==0 and game.sim.crystals==0 and game.hud._objective.text.contains("доставки руды"))
	assert(not game.sim.workers.any(func(w): return w.get("driver",false) or w.get("explosives_expert",false)))
	open_approach()
	act("dynamite",Barrier)
	assert(game.sim.cells[Barrier]=="hard_rock" and not game.sim.queued.has(Barrier) and game.sim.blast_count==0)
	assert(until(func(): return game.sim.ore>=20 and game.sim.crystals>=2 and game.sim.workers.all(func(w): return w.state=="idle"),150))
	if "--early-support" in OS.get_cmdline_user_args():
		# Building and qualifying a driver ahead of discovery remains legal;
		# no brittle order check demands a repeated course after discovery.
		build_and_train_driver()
		assert(until(func(): return game.sim.workers.any(func(w): return w.get("driver",false) and w.state=="idle"),35))
		assert(not game.sim.finished)
		act("upgrade",Depot)
		train_specialist()
		act("dynamite",Barrier)
		assert(until(func(): return game.sim.finished,85))
		assert(game.sim.workers.any(func(w): return w.get("recovery_rig",false) and w.get("driver",false) and w.cell==Depot))
		print("M06_EARLY_DRIVER_OK: ",game.sim.elapsed_active_seconds()," seconds, no repeat training")
		quit()
		return
	act("dig",Depot)
	assert(game.hud._explosives_action.visible and game.hud._explosives_action.disabled)
	act("upgrade",Depot)
	assert(game.sim.structures[Depot].level==2 and game.sim.ore==15)
	if "personal-school" in OS.get_cmdline_user_args():
		game.hud.save_requested.emit();assert(Save.read_slot().state.structures[Depot].level==2)
		print("PERSONAL_M06_SCHOOL_OK actual 20 ore and paid Tool Store II, no qualification seeded");quit();return
	train_specialist()
	act("dynamite",Barrier)
	assert(game.sim.queued.has(Barrier))
	assert(until(func(): return game.sim.revealed.has(Rig) and game.sim.blast_count==1,55))
	assert(not game.sim.finished and not game.sim.recovered_vehicle)
	assert(game.hud._objective.text.contains("Постройте станцию воздуха"))
	assert(until(func(): return game.sim.workers[0].state=="idle",30))
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Rig)
	assert(until(func(): return game.sim.workers[0].cell==Rig and game.sim.workers[0].state=="idle",65))
	assert(game.sim.workers[0].vehicle=="" and not game.sim.workers[0].get("recovery_rig",false) and not game.sim.finished)
	var check_power := "--support-safety" in OS.get_cmdline_user_args()
	if check_power:
		var price_before := Vector2i(game.sim.ore,game.sim.crystals)
		act("support_station",Vector2i(9,2))
		assert(not game.sim.construction_sites.has(Vector2i(9,2)) and Vector2i(game.sim.ore,game.sim.crystals)==price_before)
	build_and_train_driver(check_power)
	assert(until(func(): return game.sim.workers.any(func(w): return w.state=="recovery_return"),85))
	assert(not game.sim.finished and not game.sim.recovered_vehicle)
	assert(game.hud._objective.text.contains("возвращается"))
	assert(game.sim.workers.filter(func(w): return w.get("recovery_rig",false) and w.get("driver",false) and w.vehicle=="small_digger").size()==1)
	game.hud.save_requested.emit()
	var current := Save.read_checkpoint("m06")
	assert(current.state.strict_driver and current.state.strict_explosives_training and not current.state.recovered_vehicle)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(not game.sim.finished and game.sim.workers.any(func(w): return w.state=="recovery_return" and w.get("driver",false)))
	if "--screenshot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]) == OK)
	assert(until(func(): return game.sim.finished,85))
	assert(game.sim.workers.any(func(w): return w.get("recovery_rig",false) and w.get("driver",false) and w.cell==Depot))
	assert(game.sim.elapsed_active_seconds()<230)
	print("M06_TRAINED_RECOVERY_FRONTEND_OK: ",game.sim.elapsed_active_seconds()," seconds, no untrained recovery")
	var legacy := OS.get_environment("RR_READ_PRE_M06")
	if legacy.is_empty():
		legacy = "res://tests/fixtures/pre_trained_recovery_m06_v31.rrs"
	var old := Save.read_slot(legacy)
	assert(old.version == 31 and old.mission_id == "m06" and not old.state.strict_driver)
	assert(game._restore_mission_slot(old))
	assert(not game.sim.strict_driver and not game.sim.strict_explosives_training and game.hud._objective.text.contains("возвращается"))
	assert(until(func(): return game.sim.finished,60))
	assert(game.sim.workers.any(func(w): return w.get("recovery_rig",false) and not w.get("driver",false) and w.cell == Depot))
	if "report" in OS.get_cmdline_user_args():
		await preload("res://tests/support/recovery_report_checks.gd").verify(self,game,"Машина на базе","Small Digger вернулся на базу.")
	print("M06_GENUINE_LEGACY_RECOVERY_OK")
	quit()

func train_specialist() -> void:
	act("dig",Depot)
	assert(game.hud._explosives_action.visible and not game.hud._explosives_action.disabled)
	game.hud._explosives_action.pressed.emit()
	assert(game.sim.workers.any(func(w): return w.state=="training_explosives" and not w.get("explosives_expert",false)))
	assert(until(func(): return game.sim.workers.any(func(w): return w.get("explosives_expert",false) and w.state=="idle"),30))

func build_and_train_driver(check_power := false) -> void:
	act("support_station",Support)
	assert(game.sim.construction_sites.has(Support) and not game.sim.structures.has(Support))
	assert(until(func(): return game.sim.structures.get(Support,{}).get("powered",false),40))
	if check_power:
		var backup := Vector2i(1,2)
		act("support_station",backup)
		assert(game.sim.construction_sites.has(backup))
		assert(until(func(): return game.sim.structures.get(backup,{}).get("powered",false),40))
		assert(game.sim.crystals==0)
		act("dig",backup)
		game.hud._power_action.pressed.emit()
		act("dig",Support)
		game.hud._power_action.pressed.emit()
		assert(not game.sim.structures[Support].powered and not game.sim.structures[backup].powered)
		assert(game.hud._objective.text.contains("включите её") and game.hud._transport_action.disabled)
		game.hud._transport_action.pressed.emit()
		assert(not game.sim.workers.any(func(w): return w.state=="training_driver"))
		game.hud._power_action.pressed.emit()
		assert(game.sim.structures[Support].powered and game.sim.crystals==0)
		print("M06_SUPPORT_RECOVERY_OK: distant site free rejection; both built Supports off; one restored and usable with no crystals")
	act("dig",Support)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(game.sim.workers.any(func(w): return w.state=="training_driver" and not w.get("driver",false)))

func open_approach() -> void:
	act("dig",Approach)
	assert(until(func(): return game.sim.cells.get(Approach)=="floor",40))
	assert(game.sim.revealed.has(Barrier))

func act(action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

func until(predicate: Callable, period: float) -> bool:
	for i in range(ceili(period * 10)):
		game.sim.advance(0.1)
		game._update_fog()
		if predicate.call():
			game._process(0.0)
			return true
	game._process(0.0)
	return predicate.call()

extends SceneTree
## Use the real It's a Hold Up hazard; only lower one shield in the deterministic eviction check.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m05")
	game.set_process(false)
	var hazard := Vector2i(6,7)
	var count: int = game.sim.active_worker_count()
	var initial_goal: int = game.sim.goal
	assert(game.sim.shield_enabled and game.sim.worker_shield(0) == 100)
	_move(game,0,hazard)
	assert(_to(game,func(): return game.sim.worker_shield(0) < 100,280))
	assert(game.sim.worker_shield(0) == 75 and game.sim.active_worker_count() == count and not game.sim.finished)
	for i in range(1,game.sim.workers.size()):
		assert(game.sim.worker_shield(i) == 100)
	# A live shield written by the ordinary hazard must survive disk validation.
	assert(game.sim.workers[0].keys().any(func(k):return k is String and k=="shield"))
	assert(game._save_current_mission(),game.sim.message)
	var survived:=Save.read_slot()
	assert(survived.state.workers[0].shield==75 and survived.state.ceiling_hazards[hazard].done)
	var before_rubble: int = game.sim.rubble_depth[hazard]
	await _capture_surviving_save(game,hazard)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.worker_shield(0)==75 and game.sim.workers[0].cell==hazard)
	assert(game.sim.ceiling_hazards[hazard].done and game.sim.rubble_depth[hazard]==before_rubble)
	for _i in 20:game.sim.advance(.05)
	assert(game.sim.worker_shield(0)==75)
	game.menu.mission_selected.emit("m05")
	game.sim.workers[0]["shield"] = 25
	_move(game,0,hazard)
	assert(_to(game,func(): return game.sim.workers[0].state == "evacuated",280))
	game.world.render(game.sim)
	assert(game.world.has_node("MinerEvacuation") and not game.world.miners[0].visible)
	assert(game._selected_miner == -1 and game.sim.active_worker_count() == count - 1 and game.sim.workers.size() == count)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.workers[0].state == "evacuated")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	game.world.render(game.sim)
	assert(game.world.visible and game.sim.workers[0].state == "evacuated" and not game.world.miners[0].visible)
	assert(game.sim.active_worker_count() == count - 1 and game.sim.goal == initial_goal and not game.sim.finished)
	game.menu.mission_selected.emit("m05")
	_move(game,0,hazard)
	assert(_to(game,func(): return game.sim.worker_shield(0) == 75,280))
	game._sync_structure_inspection()
	var button: Button = game.hud._miner_evacuation
	assert(button.is_visible_in_tree() and not button.disabled)
	var ore: int = game.sim.ore
	var crystals: int = game.sim.crystals
	var elapsed: int = game.sim.elapsed_ticks
	button.pressed.emit()
	assert(game._evacuation_dialog.visible and game._evacuation_dialog.dialog_text.contains("не сможет вернуться"))
	assert(game.world.orbit_input_blocked and game.world.animation_paused)
	assert(game._evacuation_dialog.get_cancel_button().has_focus())
	game._process(0.7)
	assert(game.sim.elapsed_ticks == elapsed and game.sim.active_worker_count() == count)
	game._evacuation_dialog.get_cancel_button().pressed.emit()
	await process_frame
	assert(not game._evacuation_dialog.visible and game._evacuation_index == -1 and game.sim.worker_shield(0) == 75)
	assert(not game.world.orbit_input_blocked)
	button.pressed.emit()
	game._evacuation_dialog.get_ok_button().pressed.emit()
	await process_frame
	assert(not game._evacuation_dialog.visible and not game.sim.finished and not game.sim.failed)
	assert(game.sim.active_worker_count() == count - 1 and game._selected_miner == -1)
	assert(game.sim.workers[0].state == "evacuated" and not game.world.miners[0].visible and not button.visible)
	assert(game.sim.ore == ore and game.sim.crystals == crystals)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[0].state == "evacuated" and game.sim.active_worker_count() == count - 1)
	for i in range(1,count - 1):
		assert(game.sim.request_evacuate_worker(i))
	game.world.miner_pressed.emit(count - 1)
	assert(button.visible and button.disabled and not game.sim.request_evacuate_worker(count - 1))
	game.menu.mission_selected.emit("m02")
	game.world.miner_pressed.emit(0)
	assert(not button.visible and not game.sim.request_evacuate_worker(0))
	Save.delete_slot()
	print("M05_SHIELD_FRONTEND_OK: real cave-in, individual protection, same roster index after safe evacuation and resume")
	quit(0)

func _capture_surviving_save(game,cell:Vector2i) -> void:
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):
		return
	root.size=Vector2i(1280,720)
	game.world.focus_cell(cell,6.5)
	game.world.render(game.sim,.05)
	var target:=Vector3(cell.x,.42,cell.y)
	game.world.cam.position=target+Vector3(-3.3,4.35,2.1)
	game.world.cam.look_at(target)
	game.world.refresh_cutaway()
	game.light_rig.render(game.sim,game.world.terrain_revision())
	game.loose_resources.render(game.sim)
	game._sync_structure_inspection()
	game.hud.render(game.sim)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1])==OK)

func _move(game, miner: int, tile: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(miner)
	game.world.ground_command.emit(tile)
	assert(_to(game,func(): return game.sim.workers[miner].cell == tile,115),game.sim.message)

func _to(game, condition: Callable, frames: int) -> bool:
	for i in frames:
		if condition.call(): return true
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
	return condition.call()

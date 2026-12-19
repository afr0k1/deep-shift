extends SceneTree
## Fresh and pre-calibration saves travel through the real m10 scene.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")
const GATE := Vector2i(8,7)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	for variant in [[Save.VERSION,Tempo.AUTHORED_DRILLING_ONLY], [27,Tempo.SOFT_ROCK_ONLY], [26,Tempo.LEGACY], [27,Tempo.LEGACY]]:
		var version: int = variant[0]
		var profile: int = variant[1]
		game.menu.mission_selected.emit("m10")
		assert(game.current_id == "m10" and game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY)
		# Recreate the actual prior expedition state without bypassing excavation.
		game.sim.work_tempo = profile
		assert(game.sim.cells[GATE] == "wall" and game.sim.revealed.has(GATE))
		game.hud.select_mode("dig")
		game.world.tile_pressed.emit(GATE)
		var index := -1
		for i in 500:
			game.sim.advance(0.05)
			game._update_fog()
			index = game.sim.workers.find_custom(func(w): return w.state == "digging" and w.target == GATE and w.progress > .25 and w.progress < .65)
			if index >= 0:
				break
		assert(index >= 0)
		var progress: float = game.sim.workers[index].progress
		var clock: float = game.sim._clock
		if version == Save.VERSION:
			game.hud.save_requested.emit()
		else:
			var slot := Save.capture("m10",game.sim)
			slot.version = version
			var payload := var_to_bytes(slot)
			var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
			assert(file != null)
			file.store_buffer(Save.MAGIC.to_ascii_buffer())
			file.store_buffer(Save._digest(payload))
			file.store_buffer(payload)
			file.close()
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.current_id == "m10" and game.sim.work_tempo == profile)
		assert(game.sim.queued.has(GATE) and game.sim.workers[index].progress == progress and game.sim._clock == clock)
		var worker: Dictionary = game.sim.workers[index]
		var duration: float = game.sim._dig_duration(worker)
		assert(is_equal_approx(duration / Tempo.CLOCK_RATE, 8.0 if Tempo.uses_selective_hand_drilling(profile) else 1.5625))
		assert(game._miner_task_hint(worker).contains("%") == (Tempo.uses_selective_hand_drilling(profile)))
		game.sim.advance(duration * (1.0 - progress) + 0.1)
		assert(game.sim.cells[GATE] == "floor")
		game.hud.menu_requested.emit()
	Save.delete_slot()
	print("ERODE_WORKS_PACING_OK: fresh profile, v26/v27 legacy pacing, real mid-gate progress survives Continue")
	quit(0)

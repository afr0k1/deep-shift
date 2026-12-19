extends SceneTree

const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m10","m11","m12"]
	game.menu.mission_selected.emit("m13")
	assert(game.current_id == "m13")
	var initial: int = game.sim.workers.size()
	var arrivals: Array = []
	game.sim.reinforcement_arrived.connect(func(port,bay,index): arrivals.append([port,bay,index]))
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(game.sim.base)
	assert(game.hud._reinforcement_button.visible and not game.hud._reinforcement_button.disabled)
	game.hud._reinforcement_button.pressed.emit()
	game.sim.advance(.6)
	assert(arrivals.is_empty() and game.world._arrival_effects.is_empty())
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(not game.sim.pending_reinforcement.is_empty() and arrivals.is_empty() and game.world._arrival_effects.is_empty())
	game.sim.advance(.75)
	assert(arrivals.size() == 1 and game.sim.workers.size() == initial + 1 and game.world._arrival_effects.size() == 1)
	assert(arrivals[0][0] == game.sim.base and arrivals[0][2] == initial)
	var bay: Vector2i = game.sim.workers[initial].cell
	var effect: Node3D = game.world._arrival_effects[0]
	assert(effect.position.is_equal_approx(Vector3(bay.x,.07,bay.y)) and game.sim.revealed.has(bay))
	assert(effect.has_node("BeamCurtain") and effect.has_node("ArrivalCore") and effect.has_node("GroundRings"))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	game.sim.advance(1.0)
	assert(arrivals.size() == 1 and game.sim.workers.size() == initial + 1 and game.world._arrival_effects.is_empty())
	print("REINFORCEMENT_VISUAL_FRONTEND_OK: one actual arrival, exact exit bay, no restart/restore flash")
	quit()

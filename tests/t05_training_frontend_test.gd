extends SceneTree
## The actual t05 player sequence and the same learned worker after Continue.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t05")
	game.set_process(false)
	var depot: Vector2i = game.sim.base
	var wall := Vector2i(4,2)
	var resource := Vector2i(5,2)
	assert(game.current_id == "t05" and game.sim.strict_explosives_training)
	var old := Save.capture("t05",game.sim)
	old.version = 17
	old.state.erase("strict_explosives_training")
	old.state.erase("staged_seams")
	old.state.erase("resource_priority")
	old.state.erase("oxygen_economy")
	old.state.erase("oxygen_capacity")
	old.state.erase("defense_alert_enabled")
	old.state.erase("defense_alert_active")
	old.state.erase("shield_enabled")
	old.state.erase("docks_footprint_enabled")
	old.state.erase("work_tempo")
	old.state.erase("assisted_drill_work")
	old.state.allowed_modes = ["dig","dynamite"]
	old.state.ore = 0
	assert(game._restore_mission_slot(old) and not game.sim.strict_explosives_training)
	assert(game.hud._objective.text == "Освободите проход через твёрдую стену и добудьте кристалл.")
	_order(game,"dig",depot)
	assert(not game.hud._explosives_action.visible)
	_order(game,"dynamite",wall)
	assert(game.sim.blast_cells.has(wall))
	game.menu.mission_selected.emit("t05")
	assert(game.sim.strict_explosives_training)
	_order(game,"dig",depot)
	assert(game.hud._explosives_action.visible and game.hud._explosives_action.disabled)
	_order(game,"dynamite",wall)
	assert(not game.sim.blast_cells.has(wall) and game.sim.cells[wall] == "hard_rock")
	_order(game,"upgrade",depot)
	assert(game.sim.structures[depot].level == 2 and game.sim.ore == 0)
	_order(game,"dynamite",wall)
	assert(not game.sim.blast_cells.has(wall))
	_order(game,"dig",depot)
	assert(not game.hud._explosives_action.disabled)
	game.hud.explosives_training_requested.emit()
	var learner: int = game.sim.workers.find_custom(func(w): return w.state == "training_explosives")
	assert(learner >= 0 and not game.sim.workers[learner].get("explosives_expert",false))
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.workers[learner].state == "training_explosives")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.current_id == "t05" and game.sim.workers[learner].state == "training_explosives")
	assert(_until(game,func(): return game.sim.workers[learner].get("explosives_expert",false),440))
	_order(game,"dynamite",wall)
	assert(_until(game,func(): return not game.sim.cells[wall] in ["wall","hard_rock"],620))
	_order(game,"dig",resource)
	assert(_until(game,func(): return game.sim.finished,780) and game.sim.crystals == 1)
	print("T05_TRAINING_FRONTEND_OK: level II, physical saved training, qualified order only and real crystal delivery")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _until(game, condition: Callable, frames: int) -> bool:
	for i in frames:
		if condition.call(): return true
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
	return condition.call()

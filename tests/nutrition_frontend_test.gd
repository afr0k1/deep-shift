extends SceneTree
## Open the shipped mission, feed an actual selected miner and continue the live meal.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m16")
	game.set_process(false)
	var plant := Vector2i(2,8)
	var support := Vector2i(2,7)
	var miner := 0
	assert(game.sim.food_enabled)
	_step(game,860)
	var depleted: float = game.sim.workers[miner].get("nutrition",1.0)
	assert(depleted > 0.18 and depleted < 0.86)
	game.world.miner_pressed.emit(miner)
	assert(game.hud._food_action.visible and game.hud._food_action.disabled, "no powered support yet")
	_order(game,"power_station",plant)
	_order(game,"dig",plant)
	game.hud.energy_requested.emit()
	assert(_until(game,func(): return game.sim.structures[plant].powered,100))
	_order(game,"support_station",support)
	game.hud.select_mode("dig")
	var before: Vector2i = game.sim.workers[miner].cell
	game.world.miner_pressed.emit(miner)
	assert(game.hud._food_action.visible and not game.hud._food_action.disabled)
	game.hud._food_action.pressed.emit()
	assert(game.sim.workers[miner].state == "feeding" and game.hud._food_action.disabled)
	assert(game.sim.workers[miner].cell == before and game.sim.workers[miner].nutrition <= depleted)
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m16")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.workers[miner].state == "feeding")
	assert(_until(game,func(): return game.sim.workers[miner].state == "feeding" and game.sim.workers[miner].progress > 0.1,100))
	game.world.render(game.sim)
	var meal := game.world.miners[miner].get_node_or_null("Meal") as Node3D
	assert(meal != null and meal.visible)
	assert(_until(game,func(): return game.sim.workers[miner].nutrition >= 0.995,140))
	assert((game.sim.workers[miner].cell - support).length_squared() == 1, "physically adjacent to the station")
	game.world.render(game.sim)
	assert(not meal.visible)
	game.world.miner_pressed.emit(miner)
	assert(game.hud._food_label.text == "Еда 100%" and game.hud._food_action.disabled)
	game.menu.mission_selected.emit("m01")
	game.world.miner_pressed.emit(0)
	assert(not game.sim.food_enabled and not game.hud._food_action.visible)
	print("NUTRITION_FRONTEND_OK: opt-in gauge, powered physical meal, saved progress, no changes to m01")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _step(game, count: int) -> void:
	for i in count:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _until(game, check: Callable, frames: int) -> bool:
	for i in frames:
		if check.call(): return true
		_step(game,1)
	return check.call()

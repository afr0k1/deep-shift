extends SceneTree
## Both resources in stock remain untouched until the chosen physical pickup.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.set_process(false)
	var ore := Vector2i(3,3)
	var crystal := Vector2i(4,1)
	for preferred in ["ore","crystal"]:
		game.menu.mission_selected.emit("t01")
		assert(game.sim.resource_priority_info().first == "map")
		game.hud.priority_requested.emit("toggle_auto_collect")
		_order(game,"dig",ore)
		_order(game,"dig",crystal)
		assert(_to(game,func(): return game.sim.piles.has(ore) and game.sim.piles.has(crystal),430))
		game.hud.resource_priority_requested.emit("first_" + preferred)
		assert(game.sim.resource_priority_info().first == preferred)
		game.hud.priority_requested.emit("toggle_auto_collect")
		assert(_to(game,func(): return game.sim.workers[0].cargo == preferred,240))
		assert(not game.sim.finished)
	game.menu.mission_selected.emit("t01")
	var buttons: Dictionary = game.hud._resource_priority_buttons
	var reset: Button = buttons["reset"]
	assert(reset.disabled)
	buttons["toggle_ore"].pressed.emit()
	assert(not reset.disabled and not game.sim.resource_priority_info().ore_enabled)
	reset.pressed.emit()
	assert(reset.disabled and game.sim.resource_priority_info().ore_enabled)
	game.hud.priority_requested.emit("toggle_auto_collect")
	_order(game,"dig",ore)
	_order(game,"dig",crystal)
	assert(_to(game,func(): return game.sim.piles.has(ore) and game.sim.piles.has(crystal),430))
	game.hud.resource_priority_requested.emit("first_ore")
	game.hud.resource_priority_requested.emit("toggle_ore")
	game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.resource_priority.first == "ore")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and not game.sim.resource_priority_info().ore_enabled)
	assert(_to(game,func(): return game.sim.workers[0].cargo == "crystal",240))
	assert(_to(game,func(): return game.sim.workers[0].state == "idle",240))
	_order(game,"collect",ore)
	assert(_to(game,func(): return game.sim.workers[0].cargo == "ore",200),"explicit pickup bypasses an automatic category")
	game.hud.resource_priority_requested.emit("reset")
	assert(game.sim.resource_priority_info().first == "map" and game.sim.resource_priority_info().ore_enabled)
	print("RESOURCE_PRIORITY_FRONTEND_OK: both native orders, saved independent toggle, manual override and reset")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _to(game, condition: Callable, frames: int) -> bool:
	for i in frames:
		if condition.call(): return true
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
	return condition.call()

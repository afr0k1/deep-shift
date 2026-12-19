extends SceneTree
## Shipped mission: real grid placement, HUD request, terrain cut, resume, second cut.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var support := Vector2i(1,6)
	var gap := Vector2i(2,8)
	var station := Vector2i(5,7)
	var ore := Vector2i(5,6)
	var crystal := Vector2i(5,8)
	_order(game,"dig",gap)
	_tick(game,200)
	_order(game,"road",gap)
	assert(game.sim.structures[support].powered)
	for cell in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:
		_order(game,"dig",cell)
	_tick(game,450)
	for c in [Vector2i(3,7),Vector2i(4,7)]: _order(game,"road",c)
	_order(game,"mining_laser",station)
	assert(not game.sim.structures.has(station))
	_order(game,"upgrade",support)
	_order(game,"mining_laser",station)
	assert(game.sim.structures.get(station,{}).get("powered",false),game.sim.message)
	game._update_fog()
	game.world.render(game.sim)
	_order(game,"dig",station)
	assert(game.hud._stationary_mining_button.visible and not game.hud._stationary_mining_button.disabled)
	assert(game.world.buildings[station].node.find_child("BeamOrigin",true,false) != null)
	var stock: int = game.sim.crystals
	game.hud._stationary_mining_button.pressed.emit()
	assert(game._stationary_mining_aim and not game.world.allow_vehicle_pick)
	game.world.tile_pressed.emit(Vector2i(29,15))
	assert(game.sim.crystals == stock and game._stationary_mining_aim)
	game.world.tile_pressed.emit(ore)
	assert(game.sim.crystals == stock-1 and game.sim.stationary_mining_pulses(station) == 1,game.sim.message)
	assert(not game._stationary_mining_aim and game.world.has_node("StationaryMiningPulse") and game.sim.piles.get(ore,{}).get("ore",0) > 0)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.structures[station].mining_pulses == 1)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.stationary_mining_pulses(station) == 1)
	_order(game,"dig",station)
	game.hud._stationary_mining_button.pressed.emit()
	game.world.tile_pressed.emit(crystal)
	assert(game.sim.piles.get(crystal,{}).get("crystal",0) > 0 and game.sim.crystals == stock-1 and game.sim.stationary_mining_pulses(station) == 0)
	assert(not game.sim.finished and game.sim.goal == 35)
	print("STATIONARY_MINING_FRONTEND_OK: Oresome build, model, selected aim, visible pulse, mid-charge resume and real ore/crystal")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

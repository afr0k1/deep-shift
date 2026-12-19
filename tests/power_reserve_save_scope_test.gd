extends SceneTree
# Headless check of the actual menu/HUD save and checkpoint entry points.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Simulation := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")
const ID := Campaign.POWER_RESERVE_PRACTICE_ID
const SLOT := "user://power_reserve.rrs"
const BAY_SLOT := "user://power_bay.rrs"
const STATION := Vector2i(5,3)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	var ordinary = Simulation.new()
	ordinary.load_mission(Campaign.mission("t03"))
	assert(Save.write_slot("t03",ordinary) == OK)
	var bay = Simulation.new()
	bay.load_mission(Campaign.mission(Campaign.POWER_PRACTICE_ID))
	bay.set_meta(&"experimental_plant_facing",Vector2i.DOWN)
	bay.action_at(STATION,"power_station")
	assert(Save.write_slot(Campaign.POWER_PRACTICE_ID,bay,BAY_SLOT) == OK)
	var original_bytes := FileAccess.get_file_as_bytes(Save.SLOT)
	var bay_bytes := FileAccess.get_file_as_bytes(BAY_SLOT)
	assert(Save.read_slot().version == 31 and Save.read_slot(BAY_SLOT).version == 32)
	game.menu.mission_selected.emit(ID)
	assert(game.current_id == ID and game.sim.has_meta(Simulation.STORED_RESERVE_META))
	game.hud.select_mode("power_station")
	game.world.tile_pressed.emit(STATION)
	assert(game.sim.construction_sites.has(STATION) and game.sim.crystals == 0)
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(game.sim.auto_collect)
	game.hud.save_requested.emit()
	var reserve := Save.read_slot(SLOT)
	assert(reserve.version == 31 and reserve.state.auto_collect and Campaign.is_power_reserve_slot(reserve))
	assert(not reserve.state.has("stored_reserve_power"))
	assert(FileAccess.get_file_as_bytes(Save.SLOT) == original_bytes)
	assert(FileAccess.get_file_as_bytes(BAY_SLOT) == bay_bytes)
	var forged := reserve.duplicate(true)
	forged.state.battery_mode = true
	assert(not Campaign.is_power_reserve_slot(forged))
	game.hud.menu_requested.emit()
	game.menu.mission_checkpoint_requested.emit(ID)
	assert(game.current_id == ID and game.world.visible and game.sim.auto_collect)
	assert(game.sim.has_meta(Simulation.STORED_RESERVE_META) and game.sim.crystals == 0 and not game.sim.roads[Vector2i(3,3)])
	assert(_to(game.sim,func(): return game.sim.finished,180.0))
	assert(game.sim.crystals == 1 and game.sim.structures[STATION].powered)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "t03" and not game.sim.has_meta(Simulation.STORED_RESERVE_META))
	assert(game.sim.roads == ordinary.roads and game.sim.structures == ordinary.structures)
	print("POWER_RESERVE_SAVE_SCOPE_OK: mutable auto-collect retained, no v31/v32 overwrite, main Continue unchanged")
	quit(0)

func _to(sim, condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds / Simulation.STEP):
		if condition.call(): return true
		sim.advance(Simulation.STEP)
	return condition.call()

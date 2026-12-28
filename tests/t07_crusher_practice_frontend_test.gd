extends SceneTree
## Enter the optional range from the existing card and compare two genuinely identical walls.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Support := Vector2i(3,4)
const Pad := Vector2i(4,3)
const DrillFace := Vector2i(7,3)
const BeamFace := Vector2i(10,3)
const BeamPosition := Vector2i(8,3)
const Crystal := Vector2i(11,3)
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Campaign.catalog([]).size() == 33 and Campaign.TRAINING.size() == 8)
	assert(not Campaign.PLAYABLE.has(Campaign.CRUSHER_PRACTICE_ID))
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(game.sim.required_vehicle_kind == "granite_grinder" and game.sim.goal == 1)
	game.hud.save_requested.emit()
	var primary := Save.read_slot()
	assert(primary.mission_id == "t07" and Save.read_checkpoint("t07") == primary)
	game.hud.menu_requested.emit()
	_show_practice("Практика: Chrome Crusher")
	assert(game.current_id == Campaign.CRUSHER_PRACTICE_ID and game.sim.oxygen_remaining < 0)
	assert(game.sim.cells[DrillFace] == "hard_rock" and game.sim.cells[BeamFace] == "hard_rock")
	assert(game.sim.structures[Pad].powered and game.sim.structures[Pad].level == 1)
	_hint("Улучшите запитанный супертелепорт")
	assert(game.sim.crystals == 6 and game.sim.delivered_crystals == 0 and not game.sim.finished)
	_act("vehicle_chrome_crusher",Pad)
	assert(game.sim.crystals == 6 and not game.sim.workers.any(func(w): return w.boarding_vehicle == "chrome_crusher"))
	_act("upgrade",Pad)
	assert(game.sim.structures[Pad].level == 2 and game.sim.ore == 0)
	_hint("Обучите водителя")
	_act("vehicle_chrome_crusher",Pad)
	assert(game.sim.crystals == 6 and not game.sim.workers.any(func(w): return w.boarding_vehicle == "chrome_crusher"))
	_act("dig",Support)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(_wait(func(): return game.sim.workers.any(func(w): return w.get("driver",false))))
	_hint("Выберите Chrome Crusher")
	_act("vehicle_chrome_crusher",Pad)
	assert(game.sim.crystals == 1)
	assert(_wait(func(): return game.sim.workers.any(func(w): return w.vehicle == "chrome_crusher")))
	var rig: int = game.sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	_act("dig",DrillFace)
	assert(_wait(func(): return game.sim.workers[rig].state == "digging"),"the real rig must use its mechanical drill")
	assert(game.sim.workers[rig].target == DrillFace and game.sim._dig_duration(game.sim.workers[rig]) > 0.0)
	assert(_wait(func():return game.sim.workers[rig].path.is_empty() and game.sim.workers[rig].state=="digging"))
	var contact_tick:int=game.sim.elapsed_ticks
	var contact_progress:float=game.sim.workers[rig].progress
	assert(_wait(func(): return game.sim.cells[DrillFace] == "floor"))
	var actual_seconds:float=float(game.sim.elapsed_ticks-contact_tick)/30./.8+contact_progress
	assert(absf(actual_seconds-1.)<.12,"mechanical hard rock contact must be one real second at 1x")
	print("CRUSHER_HARD_CONTACT_SECONDS ",actual_seconds)
	assert(game.sim.crystals == 1 and game.sim.workers[rig].get("crusher_pulses",0) == 0)
	assert(game.sim.revealed.has(BeamFace) and not game.sim.revealed.has(Crystal) and not game.sim.finished)
	_hint("Подведите Chrome Crusher")
	_select_rig(rig)
	_act("crusher_beam",BeamFace)
	assert(game.sim.cells[BeamFace] == "hard_rock" and game.sim.crystals == 1 and game.sim.workers[rig].get("crusher_pulses",0) == 0)
	_select_rig(rig)
	game.world.ground_command.emit(BeamPosition)
	assert(_wait(func(): return game.sim.workers[rig].cell == BeamPosition and game.sim.workers[rig].state == "idle"))
	_select_rig(rig)
	assert(game.hud._mode_selectable("crusher_beam"))
	var step: int = game.sim.elapsed_ticks
	_act("crusher_beam",BeamFace)
	assert(game.sim.cells[BeamFace] == "floor" and game.sim.elapsed_ticks == step, "the paid beam cuts immediately")
	assert(game.sim.crystals == 0 and game.sim.workers[rig].crusher_pulses == 3 and game.sim.blast_count == 0)
	assert(not game.sim.finished and game.sim.delivered_crystals == 0)
	game.hud.save_requested.emit()
	var practice := Save.read_slot(game.CRUSHER_PRACTICE_SLOT)
	assert(practice.mission_id == Campaign.CRUSHER_PRACTICE_ID and practice.state.workers[rig].crusher_pulses == 3)
	assert(Save.read_slot() == primary and Save.read_checkpoint("t07") == primary)
	game.hud.menu_requested.emit()
	_show_practice("Продолжить практику")
	assert(game.current_id == Campaign.CRUSHER_PRACTICE_ID and game.sim.workers[rig].crusher_pulses == 3 and game.sim.crystals == 0)
	assert(game.sim.revealed.has(Crystal) and game.sim.cells[Crystal] == "crystal")
	_act("dig",Crystal)
	assert(_wait(func(): return game.sim.finished))
	game._process(0.0)
	assert(game.sim.delivered_crystals == 1 and game.hud._victory.visible and game.completed.is_empty())
	assert(game.completed_practices==[Campaign.CRUSHER_PRACTICE_ID] and preload("res://game/campaign_slots.gd").profile(1).practices==[Campaign.CRUSHER_PRACTICE_ID] and Save.read_slot() == primary and Save.read_checkpoint("t07") == primary)
	game.hud.menu_requested.emit()
	_show_practice("Сначала")
	assert(game.sim.crystals == 6 and not game.sim.finished and game.sim.cells[DrillFace] == "hard_rock")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "t07" and game.sim.required_vehicle_kind == "granite_grinder" and game.sim.goal == 1)
	print("T07_CRUSHER_PRACTICE_OK real training/payment, mechanical hard drill, real charged beam, physical delivery and independent slot")
	quit(0)

func _hint(fragment: String) -> void:
	game._process(0.0)
	assert(game.hud._objective.text.contains(fragment),game.hud._objective.text)

func _select_rig(index: int) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	assert(game._selected_vehicle == index)

func _act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _show_practice(caption: String) -> void:
	game.menu._list("training")
	assert(game.menu._rows.size() == 8)
	game.menu._rows[6].pressed.emit()
	var launch := _button(game.menu._brief,caption)
	var primary := _button(game.menu._brief,"Начать заново")
	assert(is_instance_valid(launch) and launch.visible and not launch.disabled and is_instance_valid(primary))
	assert(launch.position.y + launch.size.y < primary.position.y)
	launch.pressed.emit()

func _button(node: Node,caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var found := _button(child,caption)
		if found != null:
			return found
	return null

func _wait(condition: Callable) -> bool:
	for i in 1000:
		if condition.call(): return true
		game.sim.advance(.05)
		game._update_fog()
	return condition.call()

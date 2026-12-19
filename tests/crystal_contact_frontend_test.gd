extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const NONE := Vector2i(-1,-1)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800, 480)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	for scenario in [["m01",Vector2i(4,7)],["m02",Vector2i(8,4)]]:
		var mission: String = scenario[0]
		var crystal: Vector2i = scenario[1]
		game.hud.menu_requested.emit()
		game.menu.mission_selected.emit(mission)
		assert(game.current_id == mission and not game.hud.can_focus_crystal())
		game.hud.priority_requested.emit("toggle_auto_collect")
		if mission == "m01":
			var breach := Vector2i(4,4)
			_click(game,"dig",breach)
			for i in 2000:
				if game.sim.cells.get(breach) in ["floor","rubble"]:
					break
				game.sim.advance(.05)
				game._update_fog()
			assert(game.sim.cells.get(breach) in ["floor","rubble"] and not game.hud.can_focus_crystal())
		elif mission == "m02":
			var ore := Vector2i(3,1)
			_click(game,"dig",ore)
			assert(_wait_ground(game,ore,"ore") and not game.hud.can_focus_crystal(), "ore and initial piles are not discovery")
		var before := game.world.pan as Vector3
		var contacts: Array[Vector2i] = []
		var count_contact := func(cell: Vector2i): contacts.append(cell)
		game.sim.crystal_excavated.connect(count_contact)
		_click(game,"dig",crystal)
		assert(_wait_ground(game,crystal,"crystal"))
		assert(game.hud.can_focus_crystal() and game._last_crystal_contact == crystal)
		assert(game.world.pan.is_equal_approx(before),"excavation does not pan automatically")
		assert(game.hud._status.text == game.sim.message)
		for repeated in 5:
			game._process(0.0)
			assert(contacts == [crystal] and game.hud.can_focus_crystal(), "frames neither duplicate nor change the event")
		game.sim.crystal_excavated.disconnect(count_contact)
		var status: Rect2 = game.hud._status.get_global_rect()
		var badge: Rect2 = game.hud._crystal_contact.get_global_rect()
		assert(not status.intersects(badge) and game.hud._foot.get_global_rect().encloses(badge))
		var hazard := crystal
		game.sim.collapse_sources[hazard] = {"warning":true}
		game.hud.render(game.sim)
		assert(game.hud._rockfall_warning.visible and not game.hud.can_focus_crystal())
		game.sim.collapse_sources.erase(hazard)
		game.hud.render(game.sim)
		game.hud._crystal_contact.pressed.emit()
		assert(Vector2(game.world.center.x + game.world.pan.x,game.world.center.z + game.world.pan.z).is_equal_approx(Vector2(crystal)))
		if mission == "m01":
			_click(game,"collect",crystal)
			var steps := 0
			while game.sim.piles.has(crystal) and steps < 1000:
				game.sim.advance(.05)
				steps += 1
			assert(not game.sim.piles.has(crystal))
			before = game.world.pan
			game.hud._crystal_contact.pressed.emit()
			assert(game.world.pan.is_equal_approx(before),"a stale click cannot move the camera")
			game._process(0.0)
			assert(not game.hud.can_focus_crystal() and game._last_crystal_contact == NONE)
		else:
			assert(game._save_current_mission())
			game.hud.menu_requested.emit()
			game.menu.continue_requested.emit()
			assert(game.current_id == "m02" and game.sim.piles.has(crystal) and not game.hud.can_focus_crystal() and game._last_crystal_contact == NONE, "restoring a saved pile is not an excavation contact")
	# Repeat a live excavation with normal automatic collection left on.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	assert(game.sim.auto_collect and not game.hud.can_focus_crystal())
	var auto_crystal := Vector2i(8,4)
	_click(game,"dig",auto_crystal)
	assert(_wait_ground(game,auto_crystal,"crystal") and game.hud.can_focus_crystal())
	for i in 1000:
		game.sim.advance(.05)
		if not game.sim.piles.has(auto_crystal):
			break
	assert(not game.sim.piles.has(auto_crystal))
	var pan_before := game.world.pan as Vector3
	game.hud._crystal_contact.pressed.emit()
	assert(game.world.pan.is_equal_approx(pan_before), "collection invalidates a click even before the next render")
	for repeated in 5:
		game._process(0.0)
		assert(not game.hud.can_focus_crystal() and game._last_crystal_contact == NONE)
	print("CRYSTAL_CONTACT_FRONTEND_OK m01/m02 excavated, hazard priority, pickup and save")
	quit(0)

func _click(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _wait_ground(game, cell: Vector2i, kind: String) -> bool:
	for i in 2000:
		if int(game.sim.piles.get(cell, {}).get(kind, 0)) > 0:
			game._process(0.0)
			return true
		game.sim.advance(.05)
		if i % 4 == 0:
			game._update_fog()
	return false

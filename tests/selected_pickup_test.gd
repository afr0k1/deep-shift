extends SceneTree
const Save := preload("res://game/mission_save.gd")
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const ORE := Vector2i(4,3)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("dig")
	var sim = game.sim
	assert(not sim.auto_collect and sim.piles[ORE].ore == 8)
	_select_by_mouse(game,2)
	assert(game._selected_miner == 2)
	_right_by_mouse(game,ORE)
	assert(sim.workers[2].state == "collecting" and sim.workers[2].pile_cell == ORE)
	assert(sim.workers[0].state == "idle" and sim.workers[1].state == "idle")
	assert(sim.priority_order.is_empty() and sim._available_pile(ORE).ore == 7)
	game.world.render(sim)
	assert(game.world._movement_target.is_visible_in_tree() and game.world._movement_marks[0].is_visible_in_tree())
	var endpoint: Vector3 = game.world._movement_target.position
	assert(Vector2i(roundi(endpoint.x), roundi(endpoint.z)) == ORE)
	var invalid := Save.capture("m02",sim)
	invalid.version = 26
	assert(Save._prepare(invalid).is_empty(), "a save with personal orders cannot pretend to be an older format")
	invalid = Save.capture("m02",sim)
	invalid.state.workers[0]["personal_pickup"] = true
	assert(not Save._validate(invalid))
	invalid = Save.capture("m02",sim)
	invalid.state.workers[2].personal_pickup = false
	assert(not Save._validate(invalid))
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(sim.auto_collect)
	var before: int = sim.ore
	sim.advance(0.25)
	assert(sim.workers[0].state == "collecting")
	game.hud.save_requested.emit()
	var prior := Save.read_slot()
	prior.version = 27
	prior.state.erase("classic_building_return")
	# The present-day map includes post-v27 features; removing one modern
	# field does not turn it into an authentic historical fixture.
	assert(Save._prepare(prior).is_empty(),"reject a mislabeled modern state")
	# Cold continuation below uses the real current slot written above.
	game.hud.menu_requested.emit()
	sim.workers[2].erase("personal_pickup")
	game.menu.continue_requested.emit()
	assert(game.sim.workers[2].get("personal_pickup",false))
	sim = game.sim
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(not sim.auto_collect and sim.workers[0].state == "idle" and sim.workers[1].state == "idle")
	assert(game.current_id == "m02" and sim.workers[2].state == "collecting" and sim._available_pile(ORE).ore == 7)
	for i in 500:
		sim.advance(0.05)
		if sim.workers[2].state == "hauling":
			_refused(sim,2,ORE)
		if sim.workers[2].state == "idle": break
	assert(sim.ore == before+1 and sim.piles[ORE].ore == 7)
	assert(not sim.workers[2].has("personal_pickup"))
	assert(sim.request_pickup(2,ORE))
	sim._mark_collection(ORE,true)
	assert(sim.workers[2].state == "idle" and not sim.workers[2].has("personal_pickup"))
	_refused(sim,2,ORE)
	sim._mark_collection(ORE,false)
	# Exercise scarcity and unreachable cells without persisting artificial fixtures.
	sim.piles[ORE] = {"ore":1,"crystal":1}
	assert(sim.request_pickup(2,ORE) and sim.workers[2].pile_kind == "crystal")
	assert(sim.request_pickup(1,ORE) and sim.workers[1].pile_kind == "ore")
	_refused(sim,0,ORE)
	sim._dispatch_collection([ORE])
	assert(sim.workers[0].state == "idle")
	var fake := Vector2i(99,99)
	sim.cells[fake] = "floor"
	sim.revealed[fake] = true
	sim.piles[fake] = {"ore":1,"crystal":0}
	_refused(sim,0,fake)
	sim.piles[ORE].ore += 1
	sim.fog_enabled = true
	sim.revealed.erase(ORE)
	_refused(sim,0,ORE)
	sim.revealed[ORE] = true
	sim.fog_enabled = false
	sim.workers[0].stun = 1.0
	_refused(sim,0,ORE)
	sim.workers[0].stun = 0.0
	sim.allowed_modes = ["dig"]
	_refused(sim,0,ORE)
	print("SELECTED_PICKUP_OK: Shift+RMB, Continue, delivery, competing claims and refusals")
	quit(0)

func _refused(sim,index: int,cell: Vector2i) -> void:
	var snapshot: Array = [sim.workers,sim.piles,sim.priority_order,sim.message].duplicate(true)
	assert(not sim.request_pickup(index,cell))
	assert(snapshot == [sim.workers,sim.piles,sim.priority_order,sim.message])


func _select_by_mouse(game, i: int) -> void:
	game.world.render(game.sim)
	var miner: Node3D = game.world.miners[i]
	var at := miner.global_position + Vector3(0,0.4,0)
	_aim(game,at)
	_click(MOUSE_BUTTON_LEFT,game.world.cam.unproject_position(at),true)
	_click(MOUSE_BUTTON_LEFT,game.world.cam.unproject_position(at),false)

func _right_by_mouse(game, cell: Vector2i, height := 0.0) -> void:
	var at := Vector3(cell.x,height,cell.y)
	_aim(game,at)
	var screen: Vector2 = game.world.cam.unproject_position(at)
	assert(game.world._pick(screen) == cell, "reliably pick the actual scenery tile")
	_click(MOUSE_BUTTON_RIGHT,screen,true)
	_click(MOUSE_BUTTON_RIGHT,screen,false)

func _aim(game, at: Vector3) -> void:
	game.world.cam.position = at + Vector3(-0.15,8.0,0.93)
	game.world.cam.look_at(at)

func _click(button: MouseButton, screen: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = screen
	e.pressed = down
	e.shift_pressed = button == MOUSE_BUTTON_RIGHT and down
	root.push_input(e,true)

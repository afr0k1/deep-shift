extends SceneTree
const Game := preload("res://game/main.tscn")
const SITE := Vector2i(2,1)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1420,900)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	if game.sim.auto_collect:
		game.hud.priority_requested.emit("toggle_auto_collect")
	_order(game,"upgrade",game.sim.base)
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(1,3))
	for i in 60:
		game._process(.0334)
	for cell in [Vector2i(2,3),Vector2i(2,2)]:
		_order(game,"road",cell)
		for i in 920:
			game._process(.0334)
			if game.sim.roads.has(cell):
				break
		assert(game.sim.roads.has(cell))
	_order(game,"teleport_pad",SITE)
	assert(game.sim.construction_sites.get(SITE,{}).get("ore",0) == 8)
	var peak := 0
	var previous := {}
	var placed := 0
	var continuous := 0
	for i in 1300:
		game._process(.0334)
		if not game.sim.construction_sites.has(SITE):
			break
		var team := 0
		for worker in game.sim.workers:
			if worker.state == "supply_deliver" and worker.supply_site == SITE and worker.cargo == "ore":
				team += 1
		peak = maxi(peak,team)
		var delivered: int = game.sim.construction_sites[SITE].delivered
		if delivered > placed and delivered <= 5:
			assert(delivered == placed+1)
			var matching_hand := false
			var target: Node3D = game.construction._nodes[SITE].get_meta("last_deposit")
			for id in previous:
				var worker: Dictionary = game.sim.workers[id]
				var held: Transform3D = previous[id]
				if worker.cargo.is_empty() and worker.supply_site != SITE:
					assert(target.global_transform.is_equal_approx(held),"ore must start in the previously rendered hands")
					matching_hand = true
			assert(matching_hand)
			continuous += 1
		placed = delivered
		previous.clear()
		for id in game.sim.workers.size():
			var worker: Dictionary = game.sim.workers[id]
			if worker.state != "supply_deliver" or worker.supply_site != SITE or worker.cargo != "ore" or not worker.path.is_empty() or worker.progress < .75:
				continue
			var miner: Node3D = game.world.miners[id]
			var hand := miner.get_node("HandCargo") as Node3D
			if hand.is_visible_in_tree():
				previous[id] = hand.global_transform
	assert(continuous == 5 and peak == 3 and placed == 7)
	assert(game.sim.structures.get(SITE,{}).get("kind","") == "teleport_pad")
	print("ORE_SETDOWN_FRONTEND_OK five visible handoffs, three builders, eight ore paid, construction complete")
	quit(0)

func _order(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

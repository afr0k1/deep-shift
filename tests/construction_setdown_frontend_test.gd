extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const SITE := Vector2i(1,3)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var emitted: Array[String] = []
	var actual: Array[String] = []
	game.sim.construction_audio_event.connect(func(cue,cell):
		if cell==SITE:actual.append(cue))
	game.construction.construction_cue.connect(func(cue,_cell): emitted.append(cue))
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	_order(game,"upgrade",game.sim.base)
	var road := Vector2i(1,4)
	_order(game,"road",road)
	for i in ceili(28.0*30.0):
		if game.sim.roads.get(road,false): break
		game.sim.advance(1.0/30.0)
	assert(game.sim.roads.get(road,false), "staged road must be delivered and connected")
	_order(game,"teleport_pad",SITE)
	assert(game.sim.construction_sites.has(SITE))
	# Establish presentation history before observing a new delivery after save/resume.
	game._process(0.0)
	emitted.clear()
	var carrier := -1
	for i in ceili(40.0*30.0):
		game.sim.advance(1.0/30.0)
		carrier = game.sim.workers.find_custom(func(w): return w.state == "supply_deliver" \
			and w.cargo=="ore" and w.cell == SITE and w.path.is_empty() and w.progress > 0.45)
		if carrier >= 0:
			break
	assert(carrier >= 0 and game.sim.construction_sites[SITE].delivered == 0)
	assert(game.sim.construction_sites[SITE].barriers_placed==2 and actual==["construction_barrier","construction_barrier"])
	actual.clear()
	game.world.render(game.sim)
	var miner: Node3D = game.world.miners[carrier]
	var suit: Node3D = miner.get_node("Suit")
	var ore: Node3D = miner.get_node("HandCargo")
	assert(ore.visible and suit.rotation.x > 0.05)
	assert(suit.get_node("ArmLeft").rotation.x > -0.8, "visible arms lower the carried unit")
	var phase: float = game.sim.workers[carrier].progress
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.workers[carrier].progress == phase)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[carrier].progress == phase and game.sim.construction_sites[SITE].delivered == 0)
	assert(emitted.is_empty() and actual.is_empty(), "reloading in-progress construction doesn't replay events")
	for i in ceili(4.0*30.0):
		game.sim.advance(1.0/30.0)
		if game.sim.construction_sites[SITE].delivered == 1:
			break
	assert(game.sim.construction_sites[SITE].delivered == 1)
	assert(game.sim.workers[carrier].cargo.is_empty(), "hand and stock change at the same tick")
	game._process(0.0)
	var site: Node3D = game.construction._nodes[SITE]
	assert(site.get_meta("last_deposit").get_meta("construction_material") == "ore")
	assert(emitted == ["construction_ore"] and actual == ["construction_ore"], "only a true ore delivery plays an ore cue")
	for i in ceili(100.0*30.0):
		game.sim.advance(1.0/30.0)
		if i % 3 == 0:
			game._process(0.0)
		if game.sim.structures.has(SITE):
			break
	game._process(0.0)
	assert(game.sim.structures.has(SITE) and not game.construction._nodes.has(SITE))
	assert(emitted.count("construction_complete") == 1 and emitted.count("construction_ore") == 7)
	assert(actual.count("construction_complete")==1 and actual.count("construction_ore")==8)
	assert(game.construction._pulses.has(SITE))
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	assert(game.construction._pulses.is_empty() and emitted.count("construction_complete") == 1)
	print("CONSTRUCTION_SETDOWN_OK: arrival bend, physical placement, visual/audio milestones and exactly-once resume")
	quit(0)

func _order(game: Node, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

extends SceneTree
## Use a physical foot-cargo mission and the actual dedicated truck lesson.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.set_process(false)
	game.menu.mission_selected.emit("m02")
	_act(game,"dig",Vector2i(3,1))
	_act(game,"dig",Vector2i(6,1))
	var seen := {}
	for i in 1000:
		_tick(game,1)
		if not game.sim.workers.any(func(w): return w.cargo in ["ore","crystal"]):
			continue
		game.world.render(game.sim)
		for index in game.sim.workers.size():
			var w: Dictionary = game.sim.workers[index]
			var model: Node3D = game.world.miners[index]
			assert(not model.has_node("Cargo"))
			if not w.cargo in ["ore","crystal"]:
				var old := model.get_node_or_null("HandCargo") as Node3D
				assert(old == null or not old.visible)
				continue
			var cargo := model.get_node_or_null("HandCargo") as Node3D
			assert(cargo != null and cargo.visible and cargo.get_meta("resource_kind") == w.cargo)
			assert(cargo.get_child_count() == 1 and cargo.get_child(0) is MeshInstance3D)
			var left: Node3D = model.get_node("Suit/ArmLeft/GripLeft")
			var right: Node3D = model.get_node("Suit/ArmRight/GripRight")
			var mid: Vector3 = (left.global_position+right.global_position)*.5
			assert(cargo.position.y < .66 and cargo.position.z > .18)
			assert(cargo.global_position.distance_to(mid) < .045)
			assert(cargo.global_position.distance_to(left.global_position) < .21)
			assert(cargo.global_position.distance_to(right.global_position) < .21)
			if seen.is_empty():
				game.world.camera_worker = index
				game.world.set_view_mode("eye")
				assert(not cargo.visible)
				game.world.set_view_mode("top")
				assert(cargo.visible)
			seen[w.cargo] = true
		if seen.size() == 2:
			break
	assert(seen.has("ore") and seen.has("crystal"))

	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("t04")
	for order in [["power_station",1,3],["support_station",1,2],["teleport_pad",1,4]]:
		_act(game,order[0],Vector2i(order[1],order[2]))
	_act(game,"dig",Vector2i(1,2))
	game.hud.transport_training_requested.emit()
	_tick(game,90)
	_act(game,"vehicle_truck",Vector2i(1,4))
	_tick(game,90)
	for cell in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:
		_act(game,"dig",cell)
	_tick(game,210)
	game.hud.priority_requested.emit("toggle_auto_collect")
	var loaded := -1
	for i in 930:
		_tick(game,1)
		assert(game.sim.workers.all(func(w): return w.cargo.is_empty() or w.vehicle == "small_truck"),
			"the slower truck lesson's limited exercise cargo is not removed by foot helpers")
		loaded = game.sim.workers.find_custom(func(w): return w.vehicle == "small_truck" and not w.cargo_units.is_empty())
		if loaded >= 0:
			break
	assert(loaded >= 0)
	game.world.render(game.sim)
	var bed: Node3D = game.world.fleets[loaded]
	var ore := bed.find_child("OreLoad",true,false) as Node3D
	var gems := bed.find_child("CrystalLoad",true,false) as Node3D
	assert(not ore.visible and not gems.visible)
	var group:=bed.find_child("ExtendedLoad",true,false) as Node3D
	var units:Array=game.sim.workers[loaded].cargo_units
	assert(group.get_parent().name=="TipBed" and group.get_child_count()==3)
	for j in 3:
		var slot:Node3D=group.get_child(j)
		assert(slot.visible==(j<units.size()))
		if slot.visible: assert(slot.get_child(0).visible==(units[j]=="ore") and slot.get_child(1).visible==(units[j]=="crystal"))
	assert(not game.world.miners[loaded].has_node("HandCargo"))
	print("HAND_CARGO_FRONTEND_OK: foot cargo centered in hands; training cargo stays visibly in the truck bed")
	quit(0)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

extends SceneTree
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var fixture := OS.get_environment("RR_READ_PRE_DIGGER")
	if fixture.is_empty():
		fixture = "res://tests/fixtures/pre_digger_front_m24_v31.rrs"
	var slot := Save.read_slot(fixture)
	assert(slot.version == 31 and slot.mission_id == "m24")
	var write := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	assert(write != null and write.store_buffer(FileAccess.get_file_as_bytes(fixture)))
	write.close()
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24")
	var i: int = game.sim.workers.find_custom(func(w): return w.vehicle == "small_digger" and w.vehicle_upgraded)
	assert(i >= 0)
	var miner: Dictionary = game.sim.workers[i]
	assert(miner.state == "digging" and miner.cell == Vector2i(2,3) and miner.target == Vector2i(2,2))
	assert(is_equal_approx(miner.progress,5.0/9.0))
	for j in 12:
		game.world.render(game.sim)
	var rig: Node3D = game.world.fleets[i]
	for side in [["CutterSlideLeft","Bit"],["CutterSlideRight","BitRight"],["CutterSlideCenter","BitCenter"]]:
		var slide := rig.find_child(side[0],true,false) as Node3D
		assert(slide != null and is_equal_approx(slide.position.z,.277))
		var rotor := slide.get_node(side[1]) as Node3D
		assert(absf(rotor.rotation.x) > .1 and rotor.get_node("FieldUpgrade").visible)
	print("M24_OLD_DIGGER_POSE_FRONTEND_OK genuine v135 slot, active cut retained, all three carbide rotors")
	quit()

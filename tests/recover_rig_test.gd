extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var wreck := Vector2i(4,0)
	var data := {"rows":["BWH..", "W####"],"goal":0,"require_blast":true,"recover_cell":wreck,"recover_to_base":true}
	sim.load_mission(data)
	sim.workers[1].vehicle = "small_digger"
	sim.request_move(1,sim.base)
	sim.advance(2.0)
	assert(sim.workers[1].cell == sim.base and not sim.recovered_vehicle and not sim.finished)
	sim.action_at(Vector2i(2,0),"dynamite")
	var limit := 200
	while sim.workers[0].state != "recovery_return" and limit > 0:
		sim.advance(1.0/30.0)
		limit -= 1
	assert(sim.workers[0].cell == wreck and sim.workers[0].recovery_rig and sim.workers[0].vehicle == "small_digger")
	assert(not sim.recovered_vehicle and not sim.finished)
	var slot := "user://recover_rig_test.rrs"
	assert(Save.write_slot("m06",sim,slot) == OK and Save.restore(sim,Save.read_slot(slot)))
	sim.advance(8.0)
	assert(sim.finished and sim.recovered_vehicle and sim.workers[0].cell == sim.base)
	Save.delete_slot(slot)
	data.recover_to_base = false
	sim.load_mission(data)
	sim.action_at(Vector2i(2,0),"dynamite")
	sim.advance(8.0)
	assert(sim.finished and sim.recovered_vehicle and sim.workers[0].cell == wreck and sim.workers[0].vehicle.is_empty())
	print("PASS: particular recovered Small Digger must return physically; find-only unchanged and live save works")
	_migrate_m06()
	quit()

func _migrate_m06() -> void:
	var slot := "res://tests/fixtures/pre_recover_rig_v9.rrs"
	var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(slot).slice(Save.HEADER_BYTES))
	assert(raw.version == 9 and raw.mission_id == "m06" and raw.state.blast_cells.has(Vector2i(7,3)))
	var sim = Sim.new()
	assert(Save.restore(sim,Save.read_slot(slot)))
	assert(sim.recover_to_base and not sim.recovered_vehicle)
	sim.advance(20.0)
	var rigs: Array = sim.workers.filter(func(w): return w.get("recovery_rig",false))
	assert(sim.finished and rigs.size() == 1 and rigs[0].cell == sim.base)
	print("PASS: authentic v9 m06 pending blast adopts unique drive-back victory requirement")

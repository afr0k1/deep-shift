extends SceneTree

const Sim := preload("res://game/mine_sim.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	for case in [["D",4.0],["#",8.0]]:
		var sim := Sim.new()
		sim.load_mission({"rows":["BW"+String(case[0])],"goal":99,"work_tempo":Tempo.STANDARD})
		var wall := Vector2i(2,0)
		sim.action_at(wall,"dig")
		var actual := _excavate(sim,wall,false)
		assert(absf(actual-float(case[1])) < .09, "contact duration %s measured %s real seconds" % [case[0],actual])
	var seam := Sim.new()
	var resource := Vector2i(2,0)
	seam.load_mission({"rows":["BWO..","....."],"goal":99,"collect_piles":true,"auto_collect":false,
		"staged_seams":[resource],"work_tempo":Tempo.SEAMS_ONLY})
	seam.action_at(resource,"dig")
	var total := 0.0
	for k in range(4):
		var actual := _excavate(seam,resource,true)
		total += actual
		assert(absf(10.0-actual) < .09, "four separately timed real material stages")
		assert(seam.staged_seam_remaining(resource) == 3-k)
	assert(seam.cells[resource] == "rubble" and absf(40.0 - total) < .25)
	var foot_unloaded := _straight_foot_speed(false,false)
	var foot_loaded := _straight_foot_speed(true,false)
	var foot_path := _straight_foot_speed(false,true)
	assert(absf(foot_unloaded-.65) < .025 and absf(foot_loaded/foot_unloaded-.5) < .025)
	assert(absf(foot_path/foot_unloaded-2.0) < .025)
	assert(absf(_truck_speed(false)-1.25) < .025 and absf(_truck_speed(true)-1.25) < .025)
	assert(absf(Tempo.small_digger_real_seconds(Tempo.VEHICLES_ONLY,"wall",false)-4.0) < .01)
	assert(absf(Tempo.small_digger_real_seconds(Tempo.VEHICLES_ONLY,"wall",true)-2.0) < .01)
	assert(absf(Tempo.vehicle_sim_tiles_per_second(Tempo.VEHICLES_ONLY,"rapid_rider") * Tempo.CLOCK_RATE - 1.25) < .01)

	var no_drill := Sim.new()
	no_drill.load_mission({"rows":["BWH"],"goal":99,"work_tempo":Tempo.STANDARD})
	no_drill.action_at(Vector2i(2,0),"dig")
	no_drill.advance(38.0)
	assert(no_drill.cells[Vector2i(2,0)] == "hard_rock")
	var modern := Save.capture("t02",no_drill)
	assert(Save.restore(no_drill,modern) and no_drill.work_tempo == Tempo.STANDARD)
	modern.version = 24
	modern.state.erase("work_tempo")
	modern.state.erase("assisted_drill_work")
	assert(Save.restore(no_drill,modern) and no_drill.work_tempo == Tempo.LEGACY)
	print("PC_RETAIL_PACING_OK dirt=4s loose=8s seam=4×10s, floor=%.2f carrying=%.3f path=%.2f tiles/s" % [foot_unloaded,foot_loaded,foot_path])
	quit(0)

func _excavate(sim, tile: Vector2i, staged: bool) -> float:
	var initial: int = sim.staged_seam_remaining(tile)
	var drill_ticks := 0
	var saw_contact := false
	for i in 2000:
		sim.advance(Sim.STEP)
		var worker: Dictionary = sim.workers[0]
		if worker.state == "digging" and worker.path.is_empty() and worker.progress > 0.0:
			saw_contact = true
			drill_ticks += 1
		if (staged and sim.staged_seam_remaining(tile) < initial) or (not staged and sim.cells[tile] == "floor"):
			assert(saw_contact)
			return float(drill_ticks + 1) * Sim.STEP / Tempo.CLOCK_RATE
	assert(false, "real excavation never reached completion")
	return -1.0

func _straight_foot_speed(loaded: bool, path: bool) -> float:
	var sim := Sim.new()
	sim.load_mission({"rows":["B.W....","......."],"work_tempo":Tempo.STANDARD,"goal":99,"collect_piles":true,"auto_collect":false})
	if path:
		sim.roads[Vector2i(3,0)] = true
		sim.roads[Vector2i(4,0)] = true
	if loaded:
		sim.piles[Vector2i(2,0)] = {"ore":1,"crystal":0}
		sim.action_at(Vector2i(2,0),"collect")
		for i in 45:
			sim.advance(Sim.STEP)
			if sim.workers[0].cargo == "ore": break
		assert(sim.workers[0].cargo == "ore")
	else:
		sim.request_move(0,Vector2i(4,0))
	var from: Vector2 = sim.workers[0].pos
	var seconds := .30
	sim.advance(seconds)
	return from.distance_to(sim.workers[0].pos) * Tempo.CLOCK_RATE / seconds

func _truck_speed(loaded: bool) -> float:
	var sim := Sim.new()
	sim.load_mission({"rows":["B.W....","......."],"work_tempo":Tempo.VEHICLES_ONLY,"goal":99})
	var worker: Dictionary = sim.workers[0]
	worker.vehicle = "small_truck"
	sim.request_move(0,Vector2i(4,0))
	if loaded:
		worker.cargo_units = ["ore"]
	var from: Vector2 = worker.pos
	sim.advance(.30)
	return from.distance_to(Vector2(worker.pos)) * Tempo.CLOCK_RATE / .30

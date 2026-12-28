extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const WALL := Vector2i(3,2)
var excavation_count := 0
func _initialize() -> void:
	var sim = Sim.new()
	var mission := {"rows":["SSSSSSS","SB....S","S.W#W.S","SSSSSSS"],"goal":99,"work_tempo":Sim.PcTempo.STANDARD}
	sim.load_mission(mission)
	sim.toggle_job(WALL)
	sim.advance(1.0/30.0)
	assert(sim.can_assign_drill_helper(WALL) and sim.request_drill_helper(WALL))
	assert(not sim.request_drill_helper(WALL))
	sim.advance(1.0)
	var ratio: float = sim.assisted_drill_work[WALL]
	assert(is_equal_approx(ratio,2.0/6.4 + (1.0/30.0)/6.4))
	var path := "user://drill_helper_test.rrs"
	assert(Save.write_slot("m02",sim,path) == OK and Save.restore(sim,Save.read_slot(path)))
	assert(is_equal_approx(sim.assisted_drill_work[WALL],ratio))
	assert(sim.expedition_walls_opened()==0)
	sim.excavation_sound.connect(func(_kind, cell):
		if cell == WALL: excavation_count += 1)
	sim.advance(2.3)
	assert(excavation_count == 1 and sim.cells[WALL] == "floor" and not sim.assisted_drill_work.has(WALL) and sim.workers.all(func(w): return w.target != WALL))
	assert(sim.expedition_history=={"walls":{WALL:"wall"}})
	sim.load_mission(mission)
	sim.toggle_job(WALL)
	sim.advance(1.0/30.0)
	assert(sim.request_drill_helper(WALL))
	sim.toggle_job(WALL)
	assert(not sim.assisted_drill_work.has(WALL) and sim.workers.all(func(w): return w.target != WALL))
	assert(sim.expedition_walls_opened()==0)
	sim.toggle_job(WALL)
	sim.advance(3.3)
	assert(sim.cells[WALL] == "wall")
	sim.advance(3.2)
	assert(sim.cells[WALL] == "floor")
	# Late help cannot contribute while physically walking.
	mission.rows[2] = "S.W#.WS"
	sim.load_mission(mission)
	sim.toggle_job(WALL)
	sim.advance(1.0/30.0)
	assert(sim.request_drill_helper(WALL) and sim.workers[1].state == "moving")
	var prior: float = sim.assisted_drill_work[WALL]
	sim.advance(0.5)
	assert(sim.workers[1].state == "moving" and sim.workers[1].progress == 0.0)
	assert(is_equal_approx(sim.assisted_drill_work[WALL] - prior,0.5/6.4))
	sim.advance(1.5)
	assert(sim.workers[1].state == "digging")
	prior = sim.assisted_drill_work[WALL]
	sim.workers[1].stun = 0.5
	sim.advance(0.4)
	assert(is_equal_approx(sim.assisted_drill_work[WALL] - prior,0.4/6.4))
	var valid := Save.capture("m02",sim)
	var v26 := valid.duplicate(true)
	v26.version = 26
	var migrated := Save._prepare(v26)
	assert(migrated.get("version") == Save.VERSION and migrated.state.assisted_drill_work == valid.state.assisted_drill_work)
	assert(migrated.state.workers == valid.state.workers)
	for invalid in [NAN, INF, -0.5, 1.0]:
		var broken := valid.duplicate(true)
		broken.state.assisted_drill_work[WALL] = invalid
		assert(not Save.restore(sim,broken))
	var stale := valid.duplicate(true)
	stale.state.queued.erase(WALL)
	assert(not Save.restore(sim,stale))
	stale = valid.duplicate(true)
	stale.state.cells[WALL] = "floor"
	assert(not Save.restore(sim,stale))
	var unqualified := valid.duplicate(true)
	unqualified.state.strict_tools = true
	unqualified.state.workers[0].tools = ["drill"]
	assert(not Save.restore(sim,unqualified))
	var unrelated := valid.duplicate(true)
	unrelated.state.workers[1].state = "direct_move"
	assert(not Save.restore(sim,unrelated))
	var duplicate := valid.duplicate(true)
	duplicate.state.assisted_drill_work.clear()
	assert(not Save.restore(sim,duplicate))
	# Existing diversion calls can release a driller without discarding work.
	prior = sim.assisted_drill_work[WALL]
	sim._idle(sim.workers[1])
	sim.request_move(1,Vector2i(5,1))
	assert(sim.workers[1].state == "direct_move")
	sim.advance(0.4)
	assert(is_equal_approx(sim.assisted_drill_work[WALL] - prior,0.4/6.4))
	assert(Save.restore(sim,Save.capture("m02",sim)))
	sim.advance(5.0)
	assert(sim.cells[WALL] == "floor" and excavation_count == 3)
	# Authentic v25 shape retains calibration/solo work; new fields default empty.
	var legacy := Save.read_slot("res://tests/fixtures/drill-helper-solo-v25.rrs")
	assert(Save.restore(sim,legacy) and sim.work_tempo == Sim.PcTempo.STANDARD and sim.assisted_drill_work.is_empty())
	assert(is_equal_approx(sim.workers[0].progress,1.0/6.4))
	Save.delete_slot(path)
	print("PASS: additive two-face drilling, physical solo timing, clean cancel, disk restore")
	quit()

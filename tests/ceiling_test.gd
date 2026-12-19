extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
var impacts: Array[Vector2i] = []

func _initialize() -> void:
	var sim = Sim.new()
	var target := Vector2i(2,0)
	var support := Vector2i(2,1)
	var unrelated := Vector2i(1,1)
	var data := {"rows":["BW..","..##"],"goal":9,"ceiling_hazards":[{"target":target,"support":support,"delay":3.0,"warning":1.0}]}
	sim.load_mission(data)
	sim.fog_enabled = true
	sim.revealed[Vector2i(1,0)] = true
	sim.advance(5.0)
	assert(sim.ceiling_hazards[target].remaining == 3.0 and sim.rubble_depth.is_empty())
	sim.revealed[target] = true
	sim.request_move(0,target)
	sim.advance(2.2)
	assert(sim.ceiling_hazards[target].warning and sim.cells[target] == "floor")
	var file := "user://ceiling_test.rrs"
	assert(Save.write_slot("m-ceiling",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.ceiling_collapse.connect(func(cell): impacts.append(cell))
	sim.advance(0.85)
	assert(impacts == [target] and sim.workers[0].stun > 0.0 and sim.rubble_depth[target] == 2)
	assert(sim.ceiling_hazards[target].done and not sim.ceiling_hazards[target].warning)
	assert(sim.revealed.size() == 2)
	sim.advance(10.0)
	assert(impacts.size() == 1)
	sim.fog_enabled = false
	sim.load_mission(data)
	sim.action_at(support,"reinforce")
	sim.advance(6.0)
	assert(sim.reinforced_walls.has(support) and sim.ceiling_hazards[target].done and sim.cells[target] == "floor")
	assert(impacts.size() == 1)
	sim.load_mission(data)
	sim.action_at(Vector2i(3,1),"reinforce")
	sim.advance(6.0)
	assert(sim.reinforced_walls.has(Vector2i(3,1)) and impacts.size() == 2)
	Save.delete_slot(file)
	var v9 := Save.read_slot("res://tests/fixtures/v9-battery-pickup.rrs")
	assert(v9.version == Save.VERSION and v9.state.ceiling_hazards.is_empty() and v9.state.battery_mode)
	assert(v9.state.workers[0].state == "battery_pickup" and Save.restore(sim,v9))
	sim.advance(2.5)
	assert(sim.station_charge.get(Vector2i(1,1),0.0) > 0.0 and sim.delivered_crystals == 0)
	print("PASS: warning, discovery gating, one-shot ceiling collapse and save, support prevention")
	quit()

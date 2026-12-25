extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")

func _initialize()->void:
	var sim=Sim.new()
	var origin:=Vector2i(3,3)
	var hard:=Vector2i(5,3)
	var loose:=Vector2i(3,5)
	var data={"rows":[".......",".......",".......","...W.#.",".......","...#...","B......"],"goal":99,"crystals":45,"collect_piles":true,"vehicle_parking":true}
	var file:="user://progressive_mining_test.rrs"
	# Synthetic geometry and stock for deterministic edge cases only.
	for model in ["small_laser_cutter","large_laser_cutter","chrome_crusher"]:
		sim.load_mission(data)
		var w:Dictionary=sim.workers[0];w.vehicle=model;w["driver"]=true;w["independent_driver"]=true;w["vehicle_paid_crystals"]=Sim.INDEPENDENT_VEHICLE_COSTS[model];w["progressive_mining"]=true
		sim.cells[hard]="hard_rock" # focused simulation fixture, not authored campaign resources
		var expected:int=ceili(Sim.MOBILE_MINING_RESISTANCE[model].hard_rock/Sim.MOBILE_MINING_PULSE_WORK)
		var cap:int=2 if model=="small_laser_cutter" else 4
		var initial:int=sim.crystals
		assert(sim.request_crusher_beam(0,hard) and sim.cells[hard]=="hard_rock")
		assert(is_equal_approx(sim.mobile_mining_work[hard],7.0/Sim.MOBILE_MINING_RESISTANCE[model].hard_rock))
		assert(sim.crystals==initial-1 and w.crusher_pulses==cap-1)
		assert(Save.write_slot("m-progressive-fixture",sim,file)==OK)
		var saved:=Save.read_slot(file)
		assert(Save.restore(sim,saved) and sim.workers[0].progressive_mining and sim.mobile_mining_work.has(hard))
		var bad:=saved.duplicate(true);bad.state.mobile_mining_work[hard]=1.0;assert(Save._prepare(bad).is_empty())
		bad=saved.duplicate(true);bad.state.mobile_mining_work[origin]=0.1;assert(Save._prepare(bad).is_empty())
		bad=saved.duplicate(true);bad.state.workers[0].erase("independent_driver");assert(Save._prepare(bad).is_empty())
		# Active charge belongs to its physical chassis, including its type flag.
		sim.request_dismount(0,90)
		assert(sim.parked_vehicles[origin].progressive_mining and sim.parked_vehicles[origin].crusher_pulses==cap-1 and not sim.workers[0].has("progressive_mining"))
		assert(Save.write_slot("m-progressive-fixture",sim,file)==OK and Save.restore(sim,Save.read_slot(file)))
		sim.request_parked_board(0,origin);sim.advance(.05)
		assert(sim.workers[0].vehicle==model and sim.workers[0].progressive_mining and sim.workers[0].crusher_pulses==cap-1)
		for pulse in range(1,expected):
			assert(sim.request_crusher_beam(0,hard))
			if pulse<expected-1:assert(sim.cells[hard]=="hard_rock" and sim.mobile_mining_work.has(hard))
		assert(sim.cells[hard]=="floor" and not sim.mobile_mining_work.has(hard) and sim.crystals==initial-ceili(float(expected)/cap))
		print("MOBILE_WORK_HARD_OK ",model," hits=",expected," spent=",initial-sim.crystals)
	# Real hand-ordered boring can finish an already damaged loose stone.
	sim.load_mission(data)
	sim._add_worker(Vector2i(4,5))
	var w:Dictionary=sim.workers[0];w.vehicle="large_laser_cutter";w["driver"]=true;w["independent_driver"]=true;w["vehicle_paid_crystals"]=4;w["progressive_mining"]=true
	assert(sim.request_crusher_beam(0,loose) and sim.cells[loose]=="wall" and sim.mobile_mining_work.has(loose))
	sim.action_at(loose,"dig")
	for i in 200:
		if sim.cells[loose]=="floor":break
		sim.advance(.05)
	assert(sim.cells[loose]=="floor" and not sim.mobile_mining_work.has(loose))
	Save.delete_slot(file)
	print("MOBILE_WORK_DRILL_SHARED_OK physical wall cleared once, partial map removed")
	quit()

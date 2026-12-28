extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var dock := Vector2i(2,1)
	var far_water := Vector2i(5,1)
	var far_shore := Vector2i(6,1)
	var pile := Vector2i(6,2)
	var near_water := Vector2i(3,1)
	var near_shore := Vector2i(3,2)
	sim.load_mission({"rows":["BW.~~~.","...~~~.","......."], "goal":9, "ore":14, "crystals":5,
		"collect_piles":true,"auto_collect":false})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(Vector2i(1,1),"teleport_pad")
	sim.action_at(dock,"docks")
	sim.action_at(dock,"vehicle_rider")
	sim.advance(3.0)
	assert(sim.set_rapid_rider_manual(0,true))
	assert(sim.request_rapid_rider_move(0,far_water))
	sim.advance(3.0)
	assert(sim.request_rapid_rider_exit(0,far_shore))
	sim.request_move(0,pile)
	sim.advance(2.0)
	sim.piles[pile] = {"ore":0,"crystal":1,"return_crystal":1}
	assert(not sim.can_take_rapid_cargo(0))
	sim.piles[pile]["crystal"] = 2
	assert(sim.request_take_rapid_cargo(0) and not sim.request_take_rapid_cargo(0))
	assert(sim.rapid_cargo_kind(0) == "crystal" and sim.piles[pile].crystal == 1 and sim.piles[pile].return_crystal == 1)
	sim.request_move(0,far_shore)
	sim.advance(2.0)
	assert(sim.request_reboard_rapid_rider(0) and not sim.set_rapid_rider_manual(0,false))
	assert(sim.request_rapid_rider_move(0,near_water))
	sim.advance(0.25)
	var file := "user://rapid_rider_cargo_test.rrs"
	assert(Save.write_slot("m-rider-cargo",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(3.0)
	assert(sim.request_rapid_rider_exit(0,near_shore) and sim.crystals == 0 and sim.delivered_crystals == 0)
	assert(sim.rapid_cargo_kind(0) == "crystal")
	sim.fog_enabled = true
	sim.revealed[near_shore] = true
	sim.revealed[near_water] = true
	assert(not sim.request_deliver_rapid_cargo(0))
	for cell in sim.cells:
		sim.revealed[cell] = true
	assert(sim.request_deliver_rapid_cargo(0) and not sim.request_deliver_rapid_cargo(0))
	assert(sim.crystals == 0 and sim.rapid_cargo_kind(0) == "")
	sim.advance(8.0)
	assert(sim.crystals == 1 and sim.delivered_crystals == 1 and sim.workers.size() == 1)
	sim.advance(8.0)
	assert(sim.crystals == 1 and sim.piles[pile].crystal == 1)
	assert(sim.expedition_ore_delivered()==0)
	# Same paid boat, now carry untouched ore in a second physical voyage.
	sim.request_move(0,near_shore);sim.advance(5.);assert(sim.workers[0].cell==near_shore)
	assert(sim.request_reboard_rapid_rider(0))
	assert(sim.request_rapid_rider_move(0,far_water));sim.advance(4.)
	assert(sim.request_rapid_rider_exit(0,far_shore));sim.request_move(0,pile);sim.advance(3.);assert(sim.workers[0].cell==pile)
	sim.piles[pile]["ore"]=1
	assert(sim.request_take_rapid_cargo(0) and sim.rapid_cargo_kind(0)=="ore")
	sim.request_move(0,far_shore);sim.advance(3.);assert(sim.workers[0].cell==far_shore)
	assert(sim.request_reboard_rapid_rider(0));assert(sim.request_rapid_rider_move(0,near_water));sim.advance(.25)
	assert(Save.write_slot("m-rider-cargo",sim,file)==OK and Save.restore(sim,Save.read_slot(file)))
	assert(sim.expedition_ore_delivered()==0);sim.advance(4.)
	assert(sim.request_rapid_rider_exit(0,near_shore));assert(sim.request_deliver_rapid_cargo(0));sim.advance(8.)
	assert(sim.expedition_ore_delivered()==1 and sim.workers[0].cargo=="")

	Save.delete_slot(file)
	print("PASS: Rapid Rider one load, physical shore pickup/steering/haul, mid-water save, refunded crystal exclusion")
	quit()

extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var plant := Vector2i(0,1)
	var pad := Vector2i(1,1)
	var support := Vector2i(2,1)
	var laser := Vector2i(3,1)
	var ore := Vector2i(4,1)
	var gem := Vector2i(5,1)
	var wall := Vector2i(6,1)
	sim.load_mission({"rows":["BW.....","....OC#","...H..."],"goal":99,"ore":11,"crystals":9,"studs":3,"collect_piles":true,"auto_collect":false})
	sim.action_at(plant,"power_station")
	sim.action_at(pad,"teleport_pad")
	sim.action_at(support,"support_station")
	sim.action_at(laser,"mining_laser")
	assert(not sim.construction_sites.has(laser))
	# Ore-paid upgrade, then force a physical stud-priced laser order.
	sim.studs = 0
	sim.action_at(support,"upgrade")
	sim.studs = 3
	sim.action_at(laser,"mining_laser")
	assert(sim.construction_sites[laser].studs == 3 and sim.crystals == 5 and sim.ore == 0 and sim.studs == 0)
	var file := "user://stationary_mining_laser_test.rrs"
	sim.advance(2.0)
	assert(Save.write_slot("m-laser",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(15.0)
	assert(sim.stationary_mining_range(laser) == 5 and sim.stationary_mining_capacity(laser) == 2)
	sim.structures[laser].powered = false
	assert(not sim.request_stationary_mining_pulse(laser,ore) and sim.crystals == 5)
	sim.structures[laser].powered = true
	sim.fog_enabled = true
	sim.revealed[laser] = true
	assert(not sim.request_stationary_mining_pulse(laser,ore) and sim.crystals == 5)
	for tile in sim.cells:
		sim.revealed[tile] = true
	assert(not sim.request_stationary_mining_pulse(laser,gem))
	assert(sim.expedition_walls_opened()==0)
	assert(sim.request_stationary_mining_pulse(laser,ore) and sim.piles[ore].ore == 1)
	assert(sim.expedition_history=={"walls":{ore:"ore"}})
	assert(sim.crystals == 4 and sim.stationary_mining_pulses(laser) == 1)
	assert(sim.discharged_crystals==0)
	assert(Save.write_slot("m-laser",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	assert(sim.request_stationary_mining_pulse(laser,gem) and sim.piles[gem].crystal == 1)
	assert(sim.crystals == 4 and sim.delivered_crystals == 0 and sim.blast_count == 0)
	assert(sim.discharged_crystals==1)
	sim.studs = 1
	sim.action_at(laser,"upgrade")
	assert(sim.structures[laser].level == 2 and sim.studs == 0 and sim.stationary_mining_capacity(laser) == 4)
	assert(sim.request_stationary_mining_pulse(laser,wall) and sim.stationary_mining_pulses(laser) == 3 and sim.crystals == 3)
	assert(sim.expedition_history=={"walls":{ore:"ore",gem:"crystal",wall:"wall"}})
	assert(sim.discharged_crystals==1)
	Save.delete_slot(file)
	print("PASS: stationary laser actual stud construction, power/fog rejection, physical deposits and charge save")
	quit()

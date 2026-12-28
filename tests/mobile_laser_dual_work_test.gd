extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
func _initialize()->void:
	var sim=Sim.new()
	var hard:=Vector2i(5,3)
	var contact:=Vector2i(3,8)
	var far:=Vector2i(3,9)
	var data={"rows":[".......",".......",".......","...W.H.",".......",".......",".......",".......","...C...","B..O..."],"goal":99,"crystals":20,"ore":40,"collect_piles":true,"vehicle_parking":true}
	var file:="user://dual_work_fixture.rrs"
	# Separate controlled model test. The actual M24 workshop receipt and
	# real second emitter position/shot are tested by the frontend suite.
	sim.load_mission(data)
	var w:Dictionary=sim.workers[0];w.vehicle="large_laser_cutter";w["driver"]=true;w["independent_driver"]=true;w["vehicle_paid_crystals"]=4;w["progressive_mining"]=true;w["vehicle_upgraded"]=true;w["cutter_scanner"]=true
	assert(sim.vehicle_upgrade_completed(w) and sim.vehicle_scanner_cost(w)==5)
	sim.fog_enabled=true
	for c in sim.cells:sim.revealed[c]=true
	sim.revealed.erase(contact);sim.revealed.erase(far)
	var known:Dictionary=sim.revealed.duplicate();var contacts:Dictionary=sim.geology_contacts()
	assert(contacts.get(contact)=="crystal" and not contacts.has(far) and sim.revealed==known)
	assert(sim.request_crusher_beam(0,hard) and sim.cells[hard]=="hard_rock" and is_equal_approx(sim.mobile_mining_work[hard],14./150.) and sim.crystals==19 and w.crusher_pulses==3)
	assert(Save.write_slot("m-dual-fixture",sim,file)==OK and Save.restore(sim,Save.read_slot(file)))
	assert(sim.expedition_walls_opened()==0)
	for p in range(2,12):
		assert(sim.request_crusher_beam(0,hard))
		assert(sim.discharged_crystals==floori(p/4.0))
		if p<11:assert(sim.cells[hard]=="hard_rock" and is_equal_approx(sim.mobile_mining_work[hard],p*14./150.))
		if p<11:assert(sim.expedition_walls_opened()==0)
	assert(sim.cells[hard]=="floor" and not sim.mobile_mining_work.has(hard) and sim.crystals==17 and sim.workers[0].crusher_pulses==1)
	assert(sim.expedition_history=={"walls":{hard:"hard_rock"}})
	assert(sim.workers[0].vehicle_upgraded and sim.workers[0].cutter_scanner)
	Save.delete_slot(file)
	print("DUAL_WORK_HARD_FIXTURE_OK 11 pulses vs 22 bare; 3 crystals vs 6; scanner radius5 no reveal; cold both kits")
	quit()

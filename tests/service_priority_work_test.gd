extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
func _initialize()->void:
	var s=Sim.new()
	var wall:=Vector2i(5,2);var plant:=Vector2i(1,3)
	var data={"rows":[".......",".......","..W..#.",".B.....","......."],"goal":99,"collect_piles":true,"ore":10,"crystals":5,"initial_piles":[{"cell":Vector2i(3,2),"ore":1}]}
	# Focused queue competition fixture, not evidence of campaign damage.
	s.load_mission(data);s.set_auto_collect(false)
	plant=Vector2i(2,3)
	s.structures[plant]={"kind":"power_station","powered":true,"level":1,"integrity":30}
	s.toggle_service_jobs()
	assert(s.job_order==["repair","brace","driver","dig","clear","build","haul"])
	s.prioritize_job("brace")
	s.adjust_job("toggle","repair")
	s.request_repair(plant);s.action_at(wall,"reinforce")
	assert(s.workers[0].state=="idle" and plant in s.pending_repairs() and wall in s.pending_wall_braces())
	s.advance(.1)
	assert(s.workers[0].state=="reinforcing" and s.workers[0].target==wall and plant in s.pending_repairs())
	var file:="user://service_priority_work.rrs"
	assert(Save.write_slot("m-service-fixture",s,file)==OK and Save.restore(s,Save.read_slot(file)))
	assert(s.job_order.front()=="brace" and not s.job_enabled("repair") and s.pending_repairs().has(plant))
	s.advance(15.)
	assert(s.reinforced_walls.has(wall) and s.structures[plant].integrity==30)
	s.adjust_job("toggle","repair");s.advance(15.)
	assert(s.structures[plant].get("integrity",100)==100)
	s.toggle_split_resource_jobs();assert(s.job_order.size()==8 and s.service_jobs_enabled())
	assert(Save.write_slot("m-service-fixture",s,file)==OK)
	var valid:=Save.read_slot(file)
	var broken:=valid.duplicate(true)
	broken.state.job_order.erase("driver")
	assert(not Save.restore(s,broken))
	broken=valid.duplicate(true);broken.state.job_order[broken.state.job_order.find("driver")]="repair"
	assert(not Save.restore(s,broken))
	broken=valid.duplicate(true);broken.state.resource_priority["paused_jobs"]=128
	assert(not Save.restore(s,broken))
	broken=valid.duplicate(true);broken.state.resource_priority["paused_jobs"]=4
	assert(not Save.restore(s,broken))
	assert(s.job_order==valid.state.job_order)

	s.toggle_service_jobs();assert(s.job_order.size()==5 and not s.service_jobs_enabled())
	assert(Save.write_slot("m-service-fixture",s,file)==OK)
	var merged:=Save.read_slot(file);merged.state.resource_priority["paused_jobs"]=16
	assert(not Save.restore(s,merged))
	assert(s.job_order.size()==5 and not s.service_jobs_enabled())

	s.adjust_job("reset");assert(s.job_order==["dig","clear","build","haul"])
	Save.delete_slot(file)
	print("SERVICE_FIXTURE_QUEUE_OK pending/cold actual brace then repair; split and merge")
	quit()

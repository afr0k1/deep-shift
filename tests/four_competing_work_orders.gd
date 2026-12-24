extends SceneTree
# Diagnostic mine, one idle worker and four genuine competing assignments.
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const WALL=Vector2i(6,1)
const RUBBLE=Vector2i(5,2)
const PARCEL=Vector2i(7,2)
const ROAD=Vector2i(1,2)
func _initialize():
	for gated in [false,true]:
		for selected in ["dig","clear","build","haul"]:
			var s=Sim.new()
			s.load_mission({"rows":["SSSSSSSSS","SB.W..#.S","S.......S","SSSSSSSSS"],"goal":99,"collect_piles":true,"staged_build":true,"ore":10,
				"initial_piles":[{"cell":PARCEL,"crystal":1}],"initial_rubble":[{"cell":RUBBLE,"depth":1}]})
			assert(s.cells[RUBBLE]=="rubble" and s.cells[WALL]=="wall" and s.piles[PARCEL].crystal==1)
			s.action_at(ROAD,"road");s.toggle_job(WALL);s.toggle_job(RUBBLE)
			assert(s.construction_sites.has(ROAD) and s.queued.has(WALL) and s.queued.has(RUBBLE) and s.workers[0].state=="idle")
			while s.job_order.find(selected)>0:s.adjust_job("up",selected)
			assert(s.job_order[0]==selected)
			if gated:
				for j in s.job_order:s.adjust_job("toggle",j)
				s.advance(.12);assert(s.workers[0].state=="idle")
				s.adjust_job("toggle",selected)
			s.advance(.12)
			var worker:Dictionary=s.workers[0]
			var verify:=func():return worker.target==(WALL if selected=="dig" else RUBBLE) if selected in ["dig","clear"] else worker.supply_site==ROAD if selected=="build" else worker.pile_cell==PARCEL
			assert(verify.call(),"wrong worker allocation for "+selected+" state "+str(worker.state))
			for j in s.job_order:
				if s.job_enabled(j):s.adjust_job("toggle",j)
			assert(verify.call(),"switching off must not abort committed work")
			var file:="user://four_real_work_classes.rrs"
			assert(Save.write_slot("m-priority",s,file)==OK)
			var s2=Sim.new();assert(Save.restore(s2,Save.read_slot(file)))
			assert(s2.job_order==s.job_order and s2.job_order.all(func(j):return not s2.job_enabled(j)))
			var before_ore:int=s2.ore
			for i in 2000:s2.advance(1./60.)
			match selected:
				"dig":assert(s2.cells[WALL]!="wall" and s2.cells[RUBBLE]=="rubble")
				"clear":assert(s2.cells[RUBBLE]=="floor" and s2.cells[WALL]=="wall")
				"haul":assert(s2.crystals==1 and not s2.piles.has(PARCEL))
				"build":assert(not s2.construction_sites.has(ROAD) and s2.roads.has(ROAD))
			assert(s2.ore==before_ore)
			var a:int=s2.crystals;var b:int=s2.ore
			s2.advance(8.);assert(s2.crystals==a and s2.ore==b)
			Save.delete_slot(file)
			print("FOUR_REAL_JOBS_FIRST ",selected," gated=",gated," kept after pause/save; stocks=",b,"/",a," road=",s2.roads.has(ROAD))
	quit()

extends SceneTree
# Actual F5s for the local M24 wall/erosion stages. Every mutated snapshot
# is detached parser input, never a played mission or a generated resource.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const HOST:=Vector2i(24,15)
const INNER:=Vector2i(24,14)
const OUTER:=Vector2i(24,16)
const SOURCE:=Vector2i(24,13)
const LANE:=[INNER,HOST,OUTER]
func _initialize():call_deferred("go")
func ok(slot:Dictionary)->bool:return not Save._prepare(slot).is_empty()
func restore_exact(slot:Dictionary):
	var s:=Sim.new();assert(Save.restore(s,slot))
	assert(s.workers==slot.state.workers and s.staged_seams==slot.state.staged_seams and s.piles==slot.state.piles and s.cells==slot.state.cells and s._erosion_cells==slot.state._erosion_cells and s._erosion_age==slot.state._erosion_age and s.erosion_cracks==slot.state.erosion_cracks and s.ore==slot.state.ore and s.crystals==slot.state.crystals and s.delivered_crystals==slot.state.delivered_crystals)
func go():
	var slot:=Save.read_slot();assert(not slot.is_empty() and ok(slot))
	restore_exact(slot)
	var a:=OS.get_cmdline_user_args();var q:Dictionary=slot.state
	if "legacy" in a or "foreign" in a:
		assert(not q.resource_priority.has("lava_pocket_seam"))
		var x:=slot.duplicate(true);x.state.resource_priority["lava_pocket_seam"]=HOST
		assert(not ok(x))
		if "legacy" in a:assert(slot.mission_id=="m24" and q.staged_seams.is_empty())
		else:assert(slot.mission_id in ["m02","m17","t03","m18"])
		print("M24_LAVA_POCKET_OLD_SCHEMA_OK actual ",slot.mission_id," tick=",q.elapsed_ticks," old material rules unchanged and foreign marker rejected");quit();return
	assert(slot.mission_id=="m24" and is_same(q.resource_priority.get("lava_pocket_seam"),HOST))
	var remaining:int=q.staged_seams[HOST];var burned:int=LANE.filter(func(p):return q.cells[p]=="lava").size()
	if "partial" in a:assert(remaining>0 and remaining<4)
	if "fresh" in a:assert(remaining==4)
	if "breach" in a:assert(remaining==0 and burned<3)
	if "burned" in a:assert(remaining==0 and burned==3)
	var i:int=q.workers.find_custom(func(w):return w.target==HOST and w.state in ["moving","digging"])
	if "mounted" in a:
		assert(remaining>0 and i>=0 and q.workers[i].vehicle=="small_digger" and q.workers[i].get("driver")==true and q.workers[i].get("vehicle_paid_crystals")==1)
	var checked:=0
	for flaw in ["marker_absent","marker_wrong","marker_float","marker_bool","marker_wrong_type","wrong_mission","extra_seam","missing_seam","fifth","negative","float_reserve","wrong_goal","wrong_air","oxygen_economy","wrong_erosion_base","wrong_road_bonus","wrong_tempo","no_tools","no_repair","no_survey","no_classic","no_alarm","wrong_wall","wrong_source","reintroduce_crystal","parked_on_lane","build_on_lane"]:
		var x:=slot.duplicate(true);var z:Dictionary=x.state
		match flaw:
			"marker_absent":z.resource_priority.erase("lava_pocket_seam")
			"marker_wrong":z.resource_priority.lava_pocket_seam=INNER
			"marker_float":z.resource_priority.lava_pocket_seam=Vector2(HOST)
			"marker_bool":z.resource_priority.lava_pocket_seam=true
			"marker_wrong_type":z.resource_priority.lava_pocket_seam=[HOST]
			"wrong_mission":x.mission_id="m17"
			"extra_seam":z.staged_seams[Vector2i(24,17)]=4
			"missing_seam":z.staged_seams.clear()
			"fifth":z.staged_seams[HOST]=5
			"negative":z.staged_seams[HOST]=-1
			"float_reserve":z.staged_seams[HOST]=3.0
			"wrong_goal":z.goal=44
			"wrong_air":z.oxygen_remaining=235.1
			"oxygen_economy":z.oxygen_economy=true
			"wrong_erosion_base":z._erosion_seconds=4.0
			"wrong_road_bonus":z._erosion_road_bonus=2.0
			"wrong_tempo":z.work_tempo=Sim.PcTempo.STANDARD
			"no_tools":z.strict_tools=false
			"no_repair":z.strict_repair=false
			"no_survey":z.resource_priority.erase("station_survey")
			"no_classic":z.erase("classic_lava_meal")
			"no_alarm":z.resource_priority.erase("field_alarm_only")
			"wrong_wall":z.cells[Vector2i(23,14)]="floor"
			"wrong_source":z.cells[SOURCE]="floor"
			"reintroduce_crystal":z.cells[Vector2i(24,17)]="crystal"
			"parked_on_lane":z.parked_vehicles[OUTER]={"kind":"small_digger","upgraded":false,"vehicle_paid_crystals":1}
			"build_on_lane":z.structures[OUTER]={"kind":"support_station","powered":false,"level":1}
		assert(not ok(x),flaw);checked+=1
	if remaining>0:
		for flaw in ["opened_interior","premature_host","premature_outer","registered_inner","registered_host","duplicate_outer","missing_outer","early_age","early_crack","early_bonus","hidden_spent"]:
			var x:=slot.duplicate(true);var z:Dictionary=x.state
			match flaw:
				"opened_interior":z.cells[INNER]="lava"
				"premature_host":z.cells[HOST]="rubble"
				"premature_outer":z.cells[OUTER]="lava"
				"registered_inner":z._erosion_cells.append(INNER)
				"registered_host":z._erosion_cells.append(HOST)
				"duplicate_outer":z._erosion_cells.append(OUTER)
				"missing_outer":z._erosion_cells.erase(OUTER)
				"early_age":z._erosion_age[OUTER]=1.
				"early_crack":z.erosion_cracks[INNER]=.2
				"early_bonus":z._erosion_bonus_cells[HOST]=true
				"hidden_spent":z.staged_seams[HOST]=3;z.revealed.erase(HOST)
			assert(not ok(x),flaw);checked+=1
		if i>=0:
			var mounted:bool=q.workers[i].vehicle=="small_digger"
			for flaw in ["cargo","cargo_units","copy_claim","no_queue","hidden_contact","wrong_face","other_vehicle","missing_driver_or_drill","unpaid","wrong_receipt","dual_ledger"]:
				if not mounted and flaw in ["unpaid","wrong_receipt"]:continue
				var x:=slot.duplicate(true);var z:Dictionary=x.state;var w:Dictionary=z.workers[i]
				match flaw:
					"cargo":w.cargo="crystal"
					"cargo_units":w.cargo_units=["crystal"]
					"copy_claim":z.workers[(i+1)%z.workers.size()]=w.duplicate(true)
					"no_queue":z.queued.erase(HOST)
					"hidden_contact":z.revealed.erase(w.cell)
					"wrong_face":w.cell=z.base;w.pos=Vector2(z.base);w.path=[]
					"other_vehicle":w.vehicle="granite_grinder"
					"missing_driver_or_drill":
						if mounted:w.erase("driver")
						else:w.tools.erase("drill")
					"unpaid":w.erase("vehicle_paid_crystals")
					"wrong_receipt":w.vehicle_paid_crystals=2
					"dual_ledger":z.assisted_drill_work[HOST]=.2
				assert(not ok(x),flaw);checked+=1
			if mounted:
				var x:=slot.duplicate(true);x.state.workers[i].tools.erase("drill");assert(ok(x),"mounted drill does not require the driver's hand drill")
	else:
		var first_live:=Vector2i(-1,-1)
		for p:Vector2i in LANE:
			if q.cells[p]=="lava":
				for flaw in ["registered_burn","aged_burn","road_burn","pile_burn"]:
					var x:=slot.duplicate(true);var z:Dictionary=x.state
					match flaw:
						"registered_burn":z._erosion_cells.append(p)
						"aged_burn":z._erosion_age[p]=1.
						"road_burn":z.roads[p]=false
						"pile_burn":z.piles[p]={"ore":0,"crystal":1}
					assert(not ok(x),flaw);checked+=1
			else:
				if first_live==Vector2i(-1,-1):first_live=p
				for flaw in ["lost_cell","duplicate_cell","invalid_terrain"]:
					var x:=slot.duplicate(true);var z:Dictionary=x.state
					match flaw:
						"lost_cell":z._erosion_cells.erase(p)
						"duplicate_cell":z._erosion_cells.append(p)
						"invalid_terrain":z.cells[p]="wall"
					assert(not ok(x),flaw);checked+=1
				if p!=first_live:
					var x:=slot.duplicate(true);x.state._erosion_age[p]=1.;x.state.erosion_cracks[p]=.2
					assert(not ok(x),"stage advanced without adjacent upstream lava");checked+=1
		if first_live!=Vector2i(-1,-1):
			for flaw in ["bad_age","bad_ratio","early_bonus_alone"]:
				var x:=slot.duplicate(true);var z:Dictionary=x.state
				match flaw:
					"bad_age":z._erosion_age[first_live]=9.;z.erosion_cracks[first_live]=1.
					"bad_ratio":z._erosion_age[first_live]=1.;z.erosion_cracks[first_live]=.9
					"early_bonus_alone":z._erosion_age.erase(first_live);z.erosion_cracks.erase(first_live);z._erosion_bonus_cells[first_live]=true
				assert(not ok(x),flaw);checked+=1
			# Parser-only road-bonus fixture: a legitimate powered path
			# leaves its bonus when later removed from the same live tile.
			var sticky:=slot.duplicate(true);var z:Dictionary=sticky.state
			z._erosion_age[first_live]=2.;z.erosion_cracks[first_live]=.25;z._erosion_bonus_cells[first_live]=true
			z.roads.erase(first_live);assert(ok(sticky))
	print("M24_LAVA_POCKET_SCHEMA_OK actual reserve=",remaining," burned=",burned," tick=",q.elapsed_ticks," claim=",q.workers[i].vehicle if i>=0 else "none"," rejected=",checked," exact restore, phase and erosion ledger");quit()

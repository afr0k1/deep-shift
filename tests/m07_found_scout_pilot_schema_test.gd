extends SceneTree
# Real F5 captures stay immutable; altered copies only exercise the parser.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const FOUND:=Vector2i(20,6)
const HOVER:=Vector2i(19,10)
func _initialize():call_deferred("go")
func ok(slot:Dictionary)->bool:return not Save._prepare(slot).is_empty()
func go():
	var a:=OS.get_cmdline_user_args()
	var slot:=Save.read_slot("res://tests/fixtures/pre_hover_clue_m07_v31.rrs") if "fixture" in a else Save.read_slot()
	assert(not slot.is_empty() and ok(slot))
	var s:Dictionary=slot.state;var restored:=Sim.new()
	assert(Save.restore(restored,slot) and restored.parked_vehicles==s.parked_vehicles and restored.workers==s.workers and restored.revealed==s.revealed and restored.elapsed_ticks==s.elapsed_ticks and restored.crystals==s.crystals and restored.ore==s.ore and restored.rescued==s.rescued)
	if "foreign" in a:
		assert(slot.mission_id!="m07" and not s.resource_priority.has("found_scout_pilot"))
		var invalid:=slot.duplicate(true);invalid.state.resource_priority["found_scout_pilot"]=FOUND;assert(not ok(invalid))
		print("M07_FOUND_PILOT_OLD_SCHEMA_OK foreign ",slot.mission_id," tick=",s.elapsed_ticks," exact restore and forbidden foreign capability");quit();return
	assert(slot.mission_id=="m07")
	var phase:String="";var rejected:=0
	if not s.resource_priority.has("found_scout_pilot"):
		assert(not restored.has_independent_driver_request(FOUND))
		if "mounted" in a or "old_mounted" in a:
			assert(not s.parked_vehicles.has(FOUND))
			assert(s.workers.any(func(w):return w.vehicle=="tunnel_scout" and w.get("pilot",false) and not w.has("vehicle_paid_crystals") and not w.has("independent_driver")))
			var invalid:=slot.duplicate(true);invalid.state.resource_priority["found_scout_pilot"]=FOUND;assert(not ok(invalid));rejected+=1
			phase="historical manual boarding" if "old_mounted" in a else "consumed after actual boarding"
		elif "old" in a or "fixture" in a:
			var rig:Dictionary=s.parked_vehicles.get(FOUND,{})
			assert(rig.get("kind")=="tunnel_scout" and not rig.has("driver_requested") and not rig.has("independent_driver") and not rig.has("vehicle_paid_crystals"))
			var invalid:=slot.duplicate(true);invalid.state.revealed[FOUND]=true;invalid.state.parked_vehicles[FOUND]["driver_requested"]=true;assert(not ok(invalid));rejected+=1
			phase="markerless old"
		else:assert(false,"expected marked mission before physical boarding")
		print("M07_FOUND_PILOT_OLD_SCHEMA_OK ",phase," tick=",s.elapsed_ticks," rejected=",rejected);quit();return
	assert(is_same(s.resource_priority.found_scout_pilot,FOUND) and s.parked_vehicles.has(FOUND))
	var rig:Dictionary=s.parked_vehicles[FOUND];var pending:bool=rig.has("driver_requested")
	var boarding:int=s.workers.find_custom(func(w):return w.state=="boarding_parked" and w.target==FOUND)
	assert(rig.kind=="tunnel_scout" and not rig.upgraded and not rig.has("independent_driver") and not rig.has("vehicle_paid_crystals") and restored.has_independent_driver_request(FOUND)==s.revealed.has(FOUND))
	if "hidden" in a:assert(not s.revealed.has(FOUND) and not pending and boarding<0)
	if "pending" in a:assert(s.revealed.has(FOUND) and pending and boarding<0 and is_same(rig.driver_requested,true))
	if "boarding" in a:assert(boarding>=0 and not pending and s.workers[boarding].get("pilot",false))
	if "revealed" in a:assert(s.revealed.has(FOUND) and not pending and boarding<0)
	for flaw in ["wrong_marker_type","wrong_marker_bool","wrong_site","wrong_mission","wrong_goal","wrong_rescue","wrong_terrain","no_fog","no_parking","no_hull","wrong_hull","paid_hull","fake_independent","fake_upgrade","water_receipt"]:
		var x:=slot.duplicate(true);var q:Dictionary=x.state
		match flaw:
			"wrong_marker_type":q.resource_priority.found_scout_pilot=Vector2(FOUND)
			"wrong_marker_bool":q.resource_priority.found_scout_pilot=true
			"wrong_site":q.resource_priority.found_scout_pilot=HOVER
			"wrong_mission":x.mission_id="m08"
			"wrong_goal":q.goal=1
			"wrong_rescue":q.rescue_goal=2
			"wrong_terrain":q.cells[FOUND]="water"
			"no_fog":q.fog_enabled=false
			"no_parking":q.vehicle_parking=false
			"no_hull":q.parked_vehicles.erase(FOUND)
			"wrong_hull":q.parked_vehicles[FOUND].kind="hover_scout"
			"paid_hull":q.parked_vehicles[FOUND]["vehicle_paid_crystals"]=3
			"fake_independent":q.parked_vehicles[FOUND]["independent_driver"]=true;q.parked_vehicles[FOUND]["vehicle_paid_crystals"]=3
			"fake_upgrade":q.parked_vehicles[FOUND].upgraded=true
			"water_receipt":q.parked_vehicles[FOUND]["water_paid_crystals"]=2
		assert(not ok(x),flaw);rejected+=1
	var forged:=slot.duplicate(true);forged.state.parked_vehicles[FOUND]["driver_requested"]=true
	if not s.revealed.has(FOUND) or boarding>=0:assert(not ok(forged));rejected+=1
	else:
		# Detached visible parked request is geometrically valid, but the
		# same unpaid hull with its opt-in marker removed must reject it.
		assert(ok(forged))
		forged.state.resource_priority.erase("found_scout_pilot");assert(not ok(forged));rejected+=1
	if pending:
		for flag in [false,1,"true"]:
			var x:=slot.duplicate(true);x.state.parked_vehicles[FOUND].driver_requested=flag;assert(not ok(x));rejected+=1
	if boarding>=0:
		for flaw in ["no_pilot","wrong_progress","diagonal_pos","whole_cell_pos","wrong_endpoint","repeat_cell","noncardinal_path","hidden_anchor"]:
			var x:=slot.duplicate(true);var v:Dictionary=x.state.workers[boarding]
			match flaw:
				"no_pilot":v.pilot=false
				"wrong_progress":v.progress=.5
				"diagonal_pos":v.pos=Vector2(v.cell)+Vector2(.25,.25)
				"whole_cell_pos":v.pos=Vector2(v.cell)+Vector2(1.,0.)
				"wrong_endpoint":
					if v.cell==FOUND:continue
					v.path=[]
				"repeat_cell":v.path.push_front(v.cell)
				"noncardinal_path":
					if (FOUND-v.cell).length_squared()<=1:continue
					v.path=[FOUND]
				"hidden_anchor":x.state.revealed.erase(v.cell)
			assert(not ok(x),flaw);rejected+=1
	print("M07_FOUND_PILOT_SCHEMA_OK tick=",s.elapsed_ticks," hidden=",not s.revealed.has(FOUND)," pending=",pending," boarding=",boarding," rejected=",rejected," exact unpaid hull restore; ordinary receipt unchanged");quit()

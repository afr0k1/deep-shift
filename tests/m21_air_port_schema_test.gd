extends SceneTree
# Validate actual F5 profiles and mutate only detached snapshots. Neither
# negative fixtures nor optional outage fixtures enter gameplay.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
func _initialize():call_deferred("go")
func ok(slot:Dictionary)->bool:return not Save._prepare(slot).is_empty()
func restore_exact(slot:Dictionary)->void:
	var s:=Sim.new();assert(Save.restore(s,slot))
	assert(s.workers==slot.state.workers and s.pending_reinforcement==slot.state.pending_reinforcement and s.crystals==slot.state.crystals and s.ore==slot.state.ore and s.oxygen_remaining==slot.state.oxygen_remaining)
	assert(s.reinforcements_enabled==slot.state.reinforcements_enabled)
func go():
	var slot:=Save.read_slot()
	assert(not slot.is_empty() and ok(slot))
	var q:Dictionary=slot.state;var a:=OS.get_cmdline_user_args()
	restore_exact(slot)
	if "foreign" in a:
		assert(slot.mission_id in ["m01","m04","m13","m08","m24"])
		var x:=slot.duplicate(true);x.state.resource_priority["air_raiders_port"]=true
		assert(not ok(x))
		print("M21_AIR_PORT_FOREIGN_SCHEMA_OK actual ",slot.mission_id," F5 tick=",q.elapsed_ticks," existing rules unchanged; new marker rejected");quit();return
	assert(slot.mission_id=="m21")
	if "old" in a:
		assert(not q.reinforcements_enabled and not q.resource_priority.has("air_raiders_port") and q.pending_reinforcement.is_empty())
		var x:=slot.duplicate(true);x.state.reinforcements_enabled=true;assert(not ok(x))
		var y:=slot.duplicate(true);y.state.resource_priority["air_raiders_port"]=true;assert(not ok(y))
		print("M21_AIR_PORT_LEGACY_SCHEMA_OK actual markerless F5 tick=",q.elapsed_ticks," old flags and roster unchanged");quit();return
	assert(is_same(q.resource_priority.get("air_raiders_port"),true) and q.reinforcements_enabled and q.oxygen_capacity==80. and q.goal==40 and q.stored_crystal_goal)
	var pending:bool=not q.pending_reinforcement.is_empty()
	if "pending" in a:assert(pending)
	if "arrival" in a:assert(q.workers.size()>7 and not pending)
	var checked:=0
	for flaw in ["marker_absent","marker_false","marker_int","marker_string","marker_null","flag_off","voluntary_off","wrong_mission","wrong_goal","delivery_not_stock","wrong_air_cap","negative_air","excess_air","nan_air","no_air_economy","wrong_tempo","wrong_base","no_fog","no_tools","wrong_objective","invented_rescue","invented_rescue_goal","missing_starter","fake_victory","stock_lost_win","no_ice_rule","no_vehicle_parking","extra_mode"]:
		var x:=slot.duplicate(true);var z:Dictionary=x.state
		match flaw:
			"marker_absent":z.resource_priority.erase("air_raiders_port")
			"marker_false":z.resource_priority.air_raiders_port=false
			"marker_int":z.resource_priority.air_raiders_port=1
			"marker_string":z.resource_priority.air_raiders_port="true"
			"marker_null":z.resource_priority.air_raiders_port=null
			"flag_off":z.reinforcements_enabled=false
			"voluntary_off":z.resource_priority.erase("voluntary_evacuation")
			"wrong_mission":x.mission_id="m13"
			"wrong_goal":z.goal=39
			"delivery_not_stock":z.stored_crystal_goal=false
			"wrong_air_cap":z.oxygen_capacity=79.
			"negative_air":z.oxygen_remaining=-1.
			"excess_air":z.oxygen_remaining=80.01
			"nan_air":z.oxygen_remaining=NAN
			"no_air_economy":z.oxygen_economy=false
			"wrong_tempo":z.work_tempo=Sim.PcTempo.STANDARD
			"wrong_base":z.base=Vector2i(1,8)
			"no_fog":z.fog_enabled=false
			"no_tools":z.strict_tools=false
			"wrong_objective":z.require_building="support_station"
			"invented_rescue":z.rescued=1
			"invented_rescue_goal":z.rescue_goal=1
			"missing_starter":z.workers.resize(6)
			"fake_victory":z.crystals=39;z.finished=true
			"stock_lost_win":z.crystals=40;z.finished=false
			"no_ice_rule":z.erase("classic_ice_drop")
			"no_vehicle_parking":z.vehicle_parking=false
			"extra_mode":z.allowed_modes=["dig"]
		assert(not ok(x),flaw);checked+=1
	# Existing crew service checkpoint forbids two current roster entries
	# claiming the same veteran. Allow legitimate starter assignments.
	if slot.has("service") and not slot.service.get("archived",false):
		var x:=slot.duplicate(true);x.service.assigned[0]="m01:0";x.service.assigned[1]="m01:0"
		assert(not ok(x));checked+=1
	if pending:
		var port:Vector2i=q.pending_reinforcement.cell
		assert(q.revealed.has(port) and q.structures[port].kind in ["tool_store","teleport_pad"])
		for flaw in ["second_order","hidden_port","support_not_port","wall_port","missing_cell","float_cell","negative_remaining","too_long","numeric_remaining","nan_remaining"]:
			var x:=slot.duplicate(true);var z:Dictionary=x.state
			match flaw:
				"second_order":z.pending_reinforcement["other_order"]={"cell":port,"remaining":1.2}
				"hidden_port":z.revealed.erase(port)
				"support_not_port":z.pending_reinforcement.cell=Vector2i(1,8)
				"wall_port":z.pending_reinforcement.cell=Vector2i.ZERO
				"missing_cell":z.pending_reinforcement.erase("cell")
				"float_cell":z.pending_reinforcement.cell=Vector2(port)
				"negative_remaining":z.pending_reinforcement.remaining=-.01
				"too_long":z.pending_reinforcement.remaining=1.21
				"numeric_remaining":z.pending_reinforcement.remaining=1
				"nan_remaining":z.pending_reinforcement.remaining=NAN
			assert(not ok(x),flaw);checked+=1
		# Detached outage/bay waiting parser fixtures only. A pending
		# teleport remains paid in time, not an already existing miner.
		var pads:Array=q.structures.keys().filter(func(p):return q.structures[p].kind=="teleport_pad" and q.revealed.has(p))
		assert(not pads.is_empty())
		var dark:=slot.duplicate(true);dark.state.pending_reinforcement.cell=pads.front()
		dark.state.structures[pads.front()].powered=false;assert(ok(dark))
		var stalled:=slot.duplicate(true);stalled.state.pending_reinforcement.remaining=0.;assert(ok(stalled))
	if q.workers.size()>7:
		var x:=slot.duplicate(true);x.state.resource_priority.erase("air_raiders_port");x.state.reinforcements_enabled=false;x.state.pending_reinforcement={}
		assert(not ok(x),"a new recruited roster cannot be downgraded to old voluntary M21");checked+=1
	print("M21_AIR_PORT_SCHEMA_OK pending=",pending," roster=",q.workers.size()," tick=",q.elapsed_ticks," negatives=",checked," real exact restore; pending can wait, historical rules intact");quit()

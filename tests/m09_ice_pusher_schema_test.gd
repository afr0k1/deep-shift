extends SceneTree
# Source slots are actual native F5 milestones. All malformed records and
# alternate cooldown/meal fixtures are detached validation data only.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func _initialize():call_deferred("go")
func ok(slot:Dictionary)->bool:return not Save._prepare(slot).is_empty()
func go():
	var slot:=Save.read_slot();assert(not slot.is_empty() and ok(slot))
	var q:Dictionary=slot.state;var a:=OS.get_cmdline_user_args()
	var restored:=Sim.new();assert(Save.restore(restored,slot))
	assert(restored.workers==q.workers and restored.monsters==q.monsters and restored.piles==q.piles and restored.ore==q.ore and restored.crystals==q.crystals and restored.oxygen_remaining==q.oxygen_remaining and restored.elapsed_ticks==q.elapsed_ticks)
	if "old" in a or "foreign" in a:
		assert(not q.resource_priority.has("ice_field_pusher"))
		if "old" in a:assert(slot.mission_id=="m09" and not restored.pusher_available() and not restored.defense_alert_enabled)
		else:assert(slot.mission_id in ["m13","m23","m25","t08"])
		var x:=slot.duplicate(true);x.state.resource_priority["ice_field_pusher"]=true
		assert(not ok(x))
		print("M09_ICE_PUSHER_OLD_SCHEMA_OK actual ",slot.mission_id," tick=",q.elapsed_ticks," old behavior retained, incompatible marker rejected");quit();return
	assert(slot.mission_id=="m09" and is_same(q.resource_priority.get("ice_field_pusher"),true) and restored.pusher_available() and not restored.freezer_available())
	var fetch:int=q.workers.find_custom(func(w):return w.get("tool_pending","")=="pusher")
	var held:int=q.workers.find_custom(func(w):return w.get("tools",[]).has("pusher"))
	var m:Dictionary=q.monsters[0];var recoil:=m.has("pusher_recovery")
	if "fetch" in a:assert(fetch>=0 and q.workers[fetch].state=="fetching_tool" and not q.workers[fetch].tools.has("pusher"))
	if "held" in a:assert(held>=0)
	if "recoil" in a:assert(recoil and m.has("defense_cooldown") and not m.has("defense_frozen"))
	if "cooldown" in a:assert(not recoil and m.has("defense_cooldown"))
	var checked:=0
	for flaw in ["marker_absent","marker_false","marker_int","marker_string","marker_null","alert_disabled","wrong_id","wrong_goal","wrong_target","return_vehicle","stock_goal","wrong_base","wrong_air","oxygen_off","wrong_air_ref","wrong_tempo","no_fog","no_ice_drop","no_ice_meal","different_den","different_kind","extra_monster","rock_defense","rock_pusher","alarm_only","freezer_held"]:
		var x:=slot.duplicate(true);var z:Dictionary=x.state
		match flaw:
			"marker_absent":z.resource_priority.erase("ice_field_pusher")
			"marker_false":z.resource_priority.ice_field_pusher=false
			"marker_int":z.resource_priority.ice_field_pusher=1
			"marker_string":z.resource_priority.ice_field_pusher="true"
			"marker_null":z.resource_priority.ice_field_pusher=null
			"alert_disabled":z.defense_alert_enabled=false
			"wrong_id":x.mission_id="m13"
			"wrong_goal":z.goal=1
			"wrong_target":z.recover_cell=Vector2i(23,14)
			"return_vehicle":z.recover_to_base=true
			"stock_goal":z.stored_crystal_goal=true
			"wrong_base":z.base=Vector2i(4,13)
			"wrong_air":z.oxygen_capacity=99.
			"oxygen_off":z.oxygen_economy=false
			"wrong_air_ref":z.resource_priority.air_reference_crew=7
			"wrong_tempo":z.work_tempo=Sim.PcTempo.LEGACY
			"no_fog":z.fog_enabled=false
			"no_ice_drop":z.erase("classic_ice_drop")
			"no_ice_meal":z.erase("classic_ice_meal")
			"different_den":z.monsters[0].den=Vector2i(11,10)
			"different_kind":z.monsters[0].kind="rock"
			"extra_monster":z.monsters.append(z.monsters[0].duplicate(true))
			"rock_defense":z.resource_priority["field_defense"]=true
			"rock_pusher":z.resource_priority["field_pusher"]=true
			"alarm_only":z.resource_priority["field_alarm_only"]=true
			"freezer_held":z.workers[0].tools.append("freezer")
		assert(not ok(x),flaw);checked+=1
	if fetch>=0 or held>=0:
		var old:=slot.duplicate(true);old.state.defense_alert_enabled=false;old.state.defense_alert_active=false;old.state.resource_priority.erase("ice_field_pusher")
		assert(not ok(old),"markerless old M09 cannot smuggle a pending/held Pusher");checked+=1
	if fetch>=0:
		for flaw in ["fetch_other_target","fetch_wrong_state","already_owned","freezer_pending","no_path","hidden_path","cargo","cargo_units","wrong_progress","forged_pos"]:
			var x:=slot.duplicate(true);var z:Dictionary=x.state;var w:Dictionary=z.workers[fetch]
			match flaw:
				"fetch_other_target":w.target=Vector2i(4,13)
				"fetch_wrong_state":w.state="idle"
				"already_owned":w.tools.append("pusher")
				"freezer_pending":w.tool_pending="freezer"
				"no_path":w.cell=Vector2i(4,13);w.pos=Vector2(w.cell);w.path=[]
				"hidden_path":z.revealed.erase(w.cell)
				"cargo":w.cargo="crystal"
				"cargo_units":w.cargo_units=["crystal"]
				"wrong_progress":w.progress=1.0
				"forged_pos":w.pos+=Vector2(.23,.23)
			assert(not ok(x),flaw);checked+=1
	if recoil:
		for flaw in ["no_cooldown","cooldown_changed","zero_recoil","too_long","wrong_recoil_type","not_roaming","repelled","frozen_ice","instead_meal","no_next","next_wall","hidden_edge","wrong_axis","too_far","nan_pos"]:
			var x:=slot.duplicate(true);var z:Dictionary=x.state;var t:Dictionary=z.monsters[0]
			match flaw:
				"no_cooldown":t.erase("defense_cooldown")
				"cooldown_changed":t.defense_cooldown=7.8
				"zero_recoil":t.pusher_recovery=0.
				"too_long":t.pusher_recovery=Sim.PUSHER_RECOVERY+.1
				"wrong_recoil_type":t.pusher_recovery=1
				"not_roaming":t.state="retreating"
				"repelled":t.repelled=true
				"frozen_ice":t["defense_frozen"]=.4
				"instead_meal":t["ice_meal_remaining"]=.2
				"no_next":t.next=Vector2i(-1,-1)
				"next_wall":z.cells[t.next]="wall"
				"hidden_edge":z.revealed.erase(t.next)
				"wrong_axis":t.pos+=Vector2(t.next-t.cell).orthogonal()*.2
				"too_far":t.pos=Vector2(t.cell)+Vector2(t.next-t.cell)*.75
				"nan_pos":t.pos=Vector2(NAN,t.pos.y)
			assert(not ok(x),flaw);checked+=1
		# Off is valid during an already existing recoil; its timer does
		# not depend on continually having a guard in the corridor.
		var off:=slot.duplicate(true);off.state.defense_alert_active=false
		assert(ok(off))
	if m.has("defense_cooldown"):
		for flaw in ["cooldown_zero","cooldown_too_long","cooldown_type","cooldown_freeze"]:
			var x:=slot.duplicate(true);var t:Dictionary=x.state.monsters[0]
			match flaw:
				"cooldown_zero":t.defense_cooldown=0.
				"cooldown_too_long":t.defense_cooldown=8.1
				"cooldown_type":t.defense_cooldown=8
				"cooldown_freeze":t["defense_frozen"]=.3
			assert(not ok(x),flaw);checked+=1
		# Detached parser fixture: genuine cooldown may outlast recoil,
		# a later meal and return to den. Do not equate cooldown to a
		# new/continuing shot. No fake meal or retreat is played here.
		var later:=slot.duplicate(true);var t:Dictionary=later.state.monsters[0]
		t.erase("pusher_recovery");t.erase("ice_loose_target");t.erase("ice_meal_remaining")
		t.defense_cooldown=3.;t.next=Vector2i(-1,-1);t.state="retreating";t.pos=Vector2(t.cell);t["ice_meal_remaining"]=.3
		assert(ok(later))
		t.erase("ice_meal_remaining");t.state="warning";t.warning=1.;assert(ok(later))
		t.state="gone";t.repelled=true;assert(ok(later))
	print("M09_ICE_PUSHER_SCHEMA_OK tick=",q.elapsed_ticks," fetch=",fetch," held=",held," recoil=",recoil," cooldown=",m.get("defense_cooldown",0.)," rejected=",checked," real exact restore and scoped records");quit()

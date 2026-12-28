extends SceneTree
# Actual native F5 milestones. Altered snapshots below never enter gameplay.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const POCKET:=Vector2i(24,15)
func _initialize():call_deferred("go")
func ok(slot:Dictionary)->bool:return not Save._prepare(slot).is_empty()
func go():
	var slot:=Save.read_slot();assert(not slot.is_empty() and ok(slot))
	var q:Dictionary=slot.state;var a:=OS.get_cmdline_user_args()
	var restored:=Sim.new();assert(Save.restore(restored,slot))
	assert(restored.workers==q.workers and restored.monsters==q.monsters and restored.piles==q.piles and restored.crystals==q.crystals and restored.ore==q.ore and restored.oxygen_remaining==q.oxygen_remaining and restored.elapsed_ticks==q.elapsed_ticks and restored.defense_alert_active==q.defense_alert_active)
	if "old" in a or "foreign" in a:
		assert(not q.resource_priority.has("lava_field_pusher"))
		if "old" in a:
			assert(slot.mission_id=="m24" and q.resource_priority.get("field_alarm_only",false) and restored.defense_alert_enabled and not restored.pusher_available() and not restored.freezer_available())
			# The marker may describe a newly authored capability when all
			# its preconditions hold; it is never inferred on historical
			# Continue. Old alarm-only snapshots cannot hide new tool state.
			var x:=slot.duplicate(true);x.state.workers[0].tools.append("pusher");assert(not ok(x))
			x=slot.duplicate(true);var m:int=x.state.monsters.find_custom(func(t):return t.kind=="lava");assert(m>=0)
			x.state.monsters[m]["defense_cooldown"]=3.;assert(not ok(x))
			if not q.resource_priority.has("lava_pocket_seam"):
				x=slot.duplicate(true);x.state.resource_priority["lava_field_pusher"]=true;assert(not ok(x))
		else:
			assert(slot.mission_id in ["m09","m13","m17","m23","m25","t08"])
			var x:=slot.duplicate(true);x.state.resource_priority["lava_field_pusher"]=true;assert(not ok(x))
		print("M24_LAVA_PUSHER_OLD_SCHEMA_OK actual ",slot.mission_id," tick=",q.elapsed_ticks," old flags/actor restored unchanged, unsupported new records rejected");quit();return
	assert(slot.mission_id=="m24" and is_same(q.resource_priority.get("lava_field_pusher"),true) and q.resource_priority.get("field_alarm_only",false) and is_same(q.resource_priority.get("lava_pocket_seam"),POCKET))
	assert(restored.defense_alert_enabled and restored.pusher_available() and not restored.freezer_available())
	var fetch:int=q.workers.find_custom(func(w):return w.get("tool_pending","")=="pusher")
	var held:int=q.workers.find_custom(func(w):return w.get("tools",[]).has("pusher"))
	var m:int=q.monsters.find_custom(func(t):return t.kind=="lava");assert(m>=0)
	var mon:Dictionary=q.monsters[m];var recoil:=mon.has("pusher_recovery")
	if "fetch" in a:assert(fetch>=0 and q.workers[fetch].state=="fetching_tool" and not q.workers[fetch].tools.has("pusher"))
	if "held" in a:assert(held>=0)
	if "recoil" in a:assert(recoil and mon.has("defense_cooldown") and not mon.has("defense_frozen"))
	if "cooldown" in a:assert(not recoil and mon.has("defense_cooldown"))
	var checked:=0
	for flaw in ["marker_false","marker_int","marker_string","marker_null","marker_without_pocket","wrong_pocket","wrong_id","old_alarm_absent","old_alarm_false","alert_disabled","field_defense","field_guard","rock_pusher","ice_pusher","wrong_kind","wrong_goal","no_lava_meal","different_air","freezer_held"]:
		var x:=slot.duplicate(true);var z:Dictionary=x.state
		match flaw:
			"marker_false":z.resource_priority.lava_field_pusher=false
			"marker_int":z.resource_priority.lava_field_pusher=1
			"marker_string":z.resource_priority.lava_field_pusher="true"
			"marker_null":z.resource_priority.lava_field_pusher=null
			"marker_without_pocket":z.resource_priority.erase("lava_pocket_seam")
			"wrong_pocket":z.resource_priority.lava_pocket_seam=Vector2i(24,14)
			"wrong_id":x.mission_id="m17"
			"old_alarm_absent":z.resource_priority.erase("field_alarm_only")
			"old_alarm_false":z.resource_priority.field_alarm_only=false
			"alert_disabled":z.defense_alert_enabled=false
			"field_defense":z.resource_priority["field_defense"]=true
			"field_guard":z.resource_priority["field_guard_duty"]=true
			"rock_pusher":z.resource_priority["field_pusher"]=true
			"ice_pusher":z.resource_priority["ice_field_pusher"]=true
			"wrong_kind":z.monster_kind="ice"
			"wrong_goal":z.goal=44
			"no_lava_meal":z.erase("classic_lava_meal")
			"different_air":z.oxygen_remaining=236.
			"freezer_held":z.workers[0].tools.append("freezer")
		assert(not ok(x),flaw);checked+=1
	if fetch>=0 or held>=0 or mon.has("defense_cooldown"):
		var old:=slot.duplicate(true);old.state.resource_priority.erase("lava_field_pusher")
		assert(not ok(old),"alarm-only historical slot can't contain new tool/recoil/cooldown");checked+=1
	if fetch>=0:
		# Parser-only second-store fixture: do not advertise a new building
		# in the current M24 UI. An existing surveyed depot record and the
		# actual route endpoint suffice; the general rule need not assume
		# every Pusher fetch ends at the original HQ anchor.
		var original:Dictionary=q.workers[fetch]
		if not original.path.is_empty() and original.path.front()!=q.base and not q.structures.has(original.path.front()):
			var alternate:=slot.duplicate(true);var z:Dictionary=alternate.state;var w:Dictionary=z.workers[fetch]
			var depot:Vector2i=original.path.front()
			z.structures[depot]={"kind":"tool_store","powered":false,"level":1}
			w.target=depot;w.path=[depot]
			assert(ok(alternate))
		for flaw in ["unknown_depot","wrong_state","already_owned","freezer_pending","no_path","hidden_path","cargo","cargo_units","wrong_progress","forged_pos"]:
			var x:=slot.duplicate(true);var z:Dictionary=x.state;var w:Dictionary=z.workers[fetch]
			match flaw:
				"unknown_depot":w.target=Vector2i(0,0)
				"wrong_state":w.state="idle"
				"already_owned":w.tools.append("pusher")
				"freezer_pending":w.tool_pending="freezer"
				"no_path":
					w.cell=Vector2i(4,8);w.pos=Vector2(w.cell);w.path=[]
				"hidden_path":z.revealed.erase(w.cell)
				"cargo":w.cargo="crystal"
				"cargo_units":w.cargo_units=["crystal"]
				"wrong_progress":w.progress=1.0
				"forged_pos":w.pos+=Vector2(.23,.23)
			assert(not ok(x),flaw);checked+=1
	if recoil:
		for flaw in ["no_cooldown","cooldown_changed","zero_recoil","too_long","wrong_recoil_type","not_roaming","repelled","frozen_lava","instead_meal","no_next","next_wall","lava_origin","lava_next","hidden_edge","wrong_axis","too_far","nan_pos","rock_actor","bat_actor"]:
			var x:=slot.duplicate(true);var z:Dictionary=x.state;var t:Dictionary=z.monsters[m]
			match flaw:
				"no_cooldown":t.erase("defense_cooldown")
				"cooldown_changed":t.defense_cooldown=7.8
				"zero_recoil":t.pusher_recovery=0.
				"too_long":t.pusher_recovery=Sim.PUSHER_RECOVERY+.1
				"wrong_recoil_type":t.pusher_recovery=1
				"not_roaming":t.state="retreating"
				"repelled":t.repelled=true
				"frozen_lava":t["defense_frozen"]=.4
				"instead_meal":t["lava_meal_remaining"]=.2;t["lava_meal_heading"]=Vector2i.RIGHT
				"no_next":t.next=Vector2i(-1,-1)
				"next_wall":z.cells[t.next]="wall"
				"lava_origin":z.cells[t.cell]="lava"
				"lava_next":z.cells[t.next]="lava"
				"hidden_edge":z.revealed.erase(t.next)
				"wrong_axis":t.pos+=Vector2(t.next-t.cell).orthogonal()*.2
				"too_far":t.pos=Vector2(t.cell)+Vector2(t.next-t.cell)*.75
				"nan_pos":t.pos=Vector2(NAN,t.pos.y)
				"rock_actor":t.kind="rock"
				"bat_actor":t.kind="bat"
			assert(not ok(x),flaw);checked+=1
		var off:=slot.duplicate(true);off.state.defense_alert_active=false
		assert(ok(off),"alarm off does not undo an already genuine recoil")
	if mon.has("defense_cooldown"):
		for flaw in ["cooldown_zero","cooldown_too_long","cooldown_type","cooldown_freeze"]:
			var x:=slot.duplicate(true);var t:Dictionary=x.state.monsters[m]
			match flaw:
				"cooldown_zero":t.defense_cooldown=0.
				"cooldown_too_long":t.defense_cooldown=8.1
				"cooldown_type":t.defense_cooldown=8
				"cooldown_freeze":t["defense_frozen"]=.3
			assert(not ok(x),flaw);checked+=1
		# Detached parser fixtures only: once recoil ended the actual
		# cooldown can coexist with a later meal or crossing a lava tile.
		var later:=slot.duplicate(true);var t:Dictionary=later.state.monsters[m]
		t.erase("pusher_recovery");t.erase("lava_meal_remaining");t.erase("lava_meal_heading")
		t.defense_cooldown=3.;t.next=Vector2i(-1,-1);t.state="retreating";t.pos=Vector2(t.cell);t["lava_meal_remaining"]=.3;t["lava_meal_heading"]=Vector2i.RIGHT;t.repelled=false
		assert(ok(later))
		t.erase("lava_meal_remaining");t.erase("lava_meal_heading")
		t.state="roaming";t.cell=Vector2i(6,8);t.pos=Vector2(t.cell)
		assert(later.state.cells[t.cell]=="lava" and ok(later))
		t.state="warning";t.warning=1.;assert(ok(later))
		t.state="gone";t.repelled=true;assert(ok(later))
	print("M24_LAVA_PUSHER_SCHEMA_OK tick=",q.elapsed_ticks," fetch=",fetch," held=",held," recoil=",recoil," cooldown=",mon.get("defense_cooldown",0.)," rejected=",checked," real exact restore; lava path only after recoil; old alarm untouched");quit()

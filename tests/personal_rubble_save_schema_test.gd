extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Simulation=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
var game
func _initialize():call_deferred("go")
func save_ok(data:Dictionary)->bool:return not Save._prepare(data).is_empty()
func wait(s,condition:Callable,max_ticks:int=1000)->bool:
	for n in max_ticks:
		if condition.call():return true
		s.advance(Simulation.STEP)
	return condition.call()
func endpoint(w:Dictionary)->Vector2i:return w.cell if w.path.is_empty() else w.path.back()
func go():
	root.size=Vector2i(1280,720);game=Game.instantiate();root.add_child(game);await process_frame;game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	for id in ["m05","m09"]:
		game.menu.mission_selected.emit(id);game.set_process(false);game._process(0.);var s=game.sim
		var rubble:=Vector2i(5,6) if id=="m05" else Vector2i(7,13)
		# Actual current mission initial state, not a fictional save geometry.
		var fresh:=Save.capture(id,s);assert(fresh.state.resource_priority.get("personal_rubble_order",false) and save_ok(fresh),id)
		var epoch58:=fresh.duplicate(true);epoch58.state.resource_priority.erase("observed_brace_route");assert(save_ok(epoch58))
		var prior:=epoch58.duplicate(true);prior.state.resource_priority.erase("personal_rubble_order")
		assert(prior.state.resource_priority.get("field_rubble_shovel",false) and save_ok(prior))
		var pre_tools:=prior.duplicate(true);pre_tools.state.resource_priority.erase("field_rubble_shovel");assert(save_ok(pre_tools))
		for flaw in ["integer","false","typo","other_mission","missing_predecessor"]:
			var invalid:=fresh.duplicate(true)
			match flaw:
				"integer":invalid.state.resource_priority.personal_rubble_order=1
				"false":invalid.state.resource_priority.personal_rubble_order=false
				"typo":invalid.state.resource_priority.erase("personal_rubble_order");invalid.state.resource_priority["personal_rubble_orderr"]=true
				"other_mission":invalid.mission_id="m04"
				"missing_predecessor":invalid.state.resource_priority.erase("field_rubble_shovel")
			assert(not save_ok(invalid),id+" marker "+flaw)
		# Wait for the ordinary mission's authored actual rockfall, no edited
		# geometry or simulated tool grant. Then make the new personal order.
		assert(wait(s,func():return s.rubble_depth.get(rubble,0)==3),id+" actual rockfall")
		game._update_fog();assert(s.revealed.has(rubble))
		var ix:int=s.workers.find_custom(func(w):return w.state=="idle" and w.stun<=0. and not w.get("tools",[]).has("shovel") and w.cell!=s.base and s._route(w.cell,s.base,false,false,false,s.fog_enabled)!=null)
		assert(ix>=0 and s.request_personal_rubble(ix,rubble))
		var worker:Dictionary=s.workers[ix];assert(worker.state=="fetching_tool" and worker.personal_rubble_target==rubble and endpoint(worker)==s.base and worker.tool_pending=="shovel" and not worker.path.is_empty())
		s.advance(Simulation.STEP);assert(worker.state=="fetching_tool" and not worker.path.is_empty() and worker.pos!=Vector2(worker.cell))
		var pending:=Save.capture(id,s);assert(save_ok(pending),id+" real pending")
		# Exercise the game's real save hotkey as well as an independently
		# named schema-test slot. Both are inside the isolated user:// profile.
		game._process(0.)
		for down in [true,false]:
			var event:=InputEventKey.new();event.keycode=KEY_F5;event.physical_keycode=KEY_F5;event.pressed=down;root.push_input(event,true)
		var f5:=Save.read_slot();assert(f5.mission_id==id and f5.state.workers[ix]==worker and f5.state.rubble_depth[rubble]==3)
		var slot_path:String="user://personal_rubble_schema_"+id+".rrs"
		assert(Save.write_slot(id,s,slot_path)==OK)
		var slot:=Save.read_slot(slot_path);assert(slot.mission_id==id and slot.state.workers[ix]==worker and slot.state.rubble_depth[rubble]==3)
		var old_claim:=pending.duplicate(true);old_claim.state.resource_priority.erase("observed_brace_route");old_claim.state.resource_priority.erase("personal_rubble_order");assert(not save_ok(old_claim))
		# Explicit negative schema fixtures mutate copies only. Unreachable
		# is an authored diagnostic island, NOT a claim about retail geography.
		for flaw in ["void","water","hidden","no_queue","zero_depth","wrong_tool","wrong_worker_state","wrong_depot","wrong_endpoint","non_cardinal","cargo","vehicle","duplicate","active_claim","wrong_type","forged_name","unreachable"]:
			var bad:=pending.duplicate(true);var q:Dictionary=bad.state;var w:Dictionary=q.workers[ix]
			match flaw:
				"void":w.personal_rubble_target=Vector2i(999,999)
				"water":q.cells[rubble]="water"
				"hidden":q.revealed.erase(rubble)
				"no_queue":q.queued.erase(rubble)
				"zero_depth":q.rubble_depth[rubble]=0
				"wrong_tool":w.tool_pending="hammer"
				"wrong_worker_state":w.state="idle"
				"wrong_depot":w.target=rubble
				"wrong_endpoint":w.path=[]
				"non_cardinal":w.path=[Vector2i(1,1),q.base]
				"cargo":w.cargo="crystal"
				"vehicle":w.vehicle="small_digger"
				"duplicate":q.workers[(ix+1)%q.workers.size()]=w.duplicate(true)
				"active_claim":
					var v:Dictionary=q.workers[(ix+1)%q.workers.size()];v.state="moving";v.target=rubble;v.tools=["drill","shovel"]
					var path=s._route(v.cell,rubble,true,false,false,true,false,v)
					if path!=null:v.path=path
				"wrong_type":w.personal_rubble_target=Vector2(rubble)
				"forged_name":w.erase("personal_rubble_target");w["personal_rubble_targte"]=rubble
				"unreachable":
					var isolated:=Vector2i(1,1);q.cells[isolated]="rubble";q.revealed[isolated]=true;q.rubble_depth[isolated]=1
					for d in Simulation.DIRECTIONS:q.cells[isolated+d]="solid_rock"
					q.queued.erase(rubble);q.queued.append(isolated);w.personal_rubble_target=isolated
					assert(not Save._valid_personal_rubble_fetch(id,q),"actual dry-route validator must reject isolated geometry")
			assert(not save_ok(bad),id+" "+flaw)
		# New Simulation instance, actual serialized checkpoint; same pending
		# claimant survives. After the real tool issue the extension vanishes
		# and ordinary mining owns the still-reserved layered mound.
		var cold=Simulation.new();assert(Save.restore(cold,slot));assert(cold.workers[ix]==worker)
		assert(wait(cold,func():return cold.workers[ix].state in ["moving","digging"] and cold.workers[ix].target==rubble and cold.workers[ix].tools.has("shovel"),500))
		assert(not cold.workers[ix].has("personal_rubble_target") and cold.queued.has(rubble) and cold.workers.filter(func(w):return w.target==rubble and w.state in ["moving","digging"]).size()==1)
		assert(save_ok(Save.capture(id,cold)))
		print("PERSONAL58_SCHEMA_OK ",id," actual rockfall + real F5 pending selected shovel fetch + cold same worker transition; predecessors accepted and 22 malformed records rejected")
	quit()

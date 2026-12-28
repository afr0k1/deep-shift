extends SceneTree
# Diagnostic authored miniature maps, not retail layouts. Actual warning and
# impact code runs on those maps. Campaign checkpoint schema is separate.
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const Campaign=preload("res://missions/campaign.gd")
const Game=preload("res://game/main.tscn")
const WALL:=Vector2i(9,3)
const FALL:=Vector2i(6,4)
const SOURCE:=Vector2i(6,5)
const OPEN_ROWS=["SSSSSSSSSSSS","SB.........S","S..........S","S........#.S","S.W........S","SW....#....S","SW.........S","SSSSSSSSSSSS"]
const CHOKE_ROWS=["SSSSSSSSSSSS","SB.........S","SSSSSSSSSSSS","SSSSSSSSS#SS","S.W........S","SWSSSS#SSSSS","SW.........S","SSSSSSSSSSSS"]
const FORK_ROWS=["SSSSSSSSSSSS","SB.........S","SSSSSSSSSSSS","SSSSSSS..#.S","S.W........S","SWSSSS#....S","SW.........S","SSSSSSSSSSSS"]
# Spy on route requests only in the synthetic tests. Never serialize this
# subclass (its counter is NOT a gameplay field).
class RouteProbe extends "res://game/mine_sim.gd":
	var route_calls:=0
	func _route(start:Vector2i,end:Vector2i,adjacent:bool,water_only:=false,allow_lava:=false,seen_only:=false,allow_flight:=false,foot:Dictionary={}):
		route_calls+=1
		return super._route(start,end,adjacent,water_only,allow_lava,seen_only,allow_flight,foot)
func _initialize():call_deferred("go")
func fixture(enabled:=true,only_way:=false,ceiling:=false,fork:=false):
	var s=RouteProbe.new()
	var data:Dictionary={"rows":FORK_ROWS if fork else (CHOKE_ROWS if only_way else OPEN_ROWS),"goal":99,"work_tempo":Sim.PcTempo.STANDARD,"starting_tools":["drill"],"field_rubble_shovel":true,"personal_rubble_order":true,"observed_brace_route":enabled,"allowed_modes":["dig","reinforce"]}
	if ceiling:data["ceiling_hazards"]=[{"target":FALL,"delay":.2,"warning":.2}]
	else:data["collapse_sources"]=[{"source":SOURCE,"target":FALL,"delay":.2,"interval":5.,"bursts":1}]
	s.load_mission(data);s.action_at(WALL,"reinforce")
	assert(s.workers[0].state=="reinforcing" and s.workers[0].target==WALL and FALL in s.workers[0].path)
	# Real pending approach begins first, not a fabricated off-centre pose.
	s.advance(Sim.STEP);assert(s.workers[0].pos!=Vector2(s.workers[0].cell) and s.cells[FALL]=="floor")
	return s
func unchanged_except_path(before:Dictionary,after:Dictionary):
	var copied:=after.duplicate(true);copied.path=before.path;assert(copied==before)
func hazard_tick(s,ceiling:bool):
	# Deliberately isolate the real hazard tick from movement, nutrition and
	# dispatch so an impact's own side effects are measured exactly.
	if ceiling:s._tick_ceiling_hazards()
	else:s._tick_collapses()
func impact(s,ceiling:bool):
	for n in 10:
		if s.cells[FALL]=="rubble":return
		hazard_tick(s,ceiling)
	assert(s.cells[FALL]=="rubble")
func schema_ok(data:Dictionary)->bool:return not Save._prepare(data).is_empty()
func go():
	for ceiling in [false,true]:
		var s=fixture(true,false,ceiling)
		var w:Dictionary=s.workers[0]
		var before:=w.duplicate(true);var edge:Vector2i=w.path.front()
		var snapshots:Array=s.workers.duplicate(true)
		# Independent fixtures for other active state/cargo, all far from
		# impact stun radius. These are not offered as save-valid actors.
		s.request_move(1,Vector2i(4,4))
		s.workers[2].state="hauling";s.workers[2].cargo="ore";s.workers[2].target=s.base;s.workers[2].path=s._route(s.workers[2].cell,s.base,false)
		s._add_worker(Vector2i(1,6));s.workers[3].state="moving";s.workers[3].target=SOURCE;s.workers[3].path=s._route(s.workers[3].cell,SOURCE,true)
		s._add_worker(Vector2i(1,6));s.workers[4].state="reinforcing";s.workers[4].target=WALL;s.workers[4].cargo="ore";s.workers[4].path=before.path.duplicate()
		s.action_at(SOURCE,"reinforce");assert(s.pending_wall_braces()==[SOURCE])
		snapshots=s.workers.duplicate(true);var queue:Array=s.pending_wall_braces().duplicate()
		var calls:int=s.route_calls
		hazard_tick(s,ceiling);assert(s.cells[FALL]=="floor" and s.workers==snapshots and s.route_calls==calls,"warning is not terrain knowledge")
		var fog:Dictionary=s.revealed.duplicate(true);var ticks:int=s.elapsed_ticks
		impact(s,ceiling)
		assert(s.rubble_depth[FALL]==(2 if ceiling else 1))
		assert(w.path.front()==edge and FALL not in w.path and w.path!=before.path and w.path.back().distance_squared_to(WALL)==1)
		var old_cost:int=s._foot_route_ticks(before.path.slice(1),false);var new_cost:int=s._foot_route_ticks(w.path.slice(1),false)
		assert(new_cost<old_cost);unchanged_except_path(before,w)
		assert(s.workers.slice(1)==snapshots.slice(1) and s.revealed==fog and s.elapsed_ticks==ticks and s.pending_wall_braces()==queue and s.route_calls==calls+1)
		print("BRACE60_IMPACT_FIXTURE_OK ceiling=",ceiling," old=",old_cost," new=",new_cost," locked edge=",edge)
		var v58=fixture(false,false,ceiling);var old:Dictionary=v58.workers[0].duplicate(true);impact(v58,ceiling)
		assert(v58.cells[FALL]=="rubble" and v58.workers[0]==old,"older marker absent retains route")
	var only=fixture(true,true,false);var old:Dictionary=only.workers[0].duplicate(true);impact(only,false);assert(only.workers[0]==old)
	# Fork fixture: preserve a legitimate, equally fast nondefault approach.
	# Both routes share the newly fallen choke before splitting at x7.
	var equal=fixture(true,false,false,true)
	var ew:Dictionary=equal.workers[0]
	var original_path:Array=ew.path.duplicate()
	ew.path=[Vector2i(3,4),Vector2i(4,4),Vector2i(5,4),FALL,Vector2i(7,4),Vector2i(7,3),Vector2i(8,3)]
	assert(ew.path!=original_path and ew.path.front()==original_path.front() and ew.path.back().distance_squared_to(WALL)==1)
	old=ew.duplicate(true);impact(equal,false)
	var preferred=equal._route(ew.path.front(),WALL,true,false,false,false,false,ew)
	assert(preferred!=null and preferred!=ew.path.slice(1) and equal._foot_route_ticks(preferred,false)==equal._foot_route_ticks(ew.path.slice(1),false))
	assert(ew==old,"equal-cost alternative must not replace the original approach")
	# A hidden impact while the synthetic prior route references it cannot
	# grant information or reroute the miner; reveal is intentionally removed
	# only in this negative fixture after the real initial route was issued.
	var hidden=fixture();hidden.fog_enabled=true
	for p in hidden.cells:hidden.revealed[p]=true
	hidden.revealed.erase(FALL);var fog:Dictionary=hidden.revealed.duplicate(true);old=hidden.workers[0].duplicate(true)
	var hidden_calls:int=hidden.route_calls;impact(hidden,false);assert(hidden.workers[0]==old and hidden.revealed==fog and hidden.route_calls==hidden_calls)
	# A saturated depth-3 tile can receive another hazard notification but
	# has not deepened, so no route search or claim mutation is possible.
	var capped=fixture();capped.cells[FALL]="rubble";capped.rubble_depth[FALL]=3;old=capped.workers[0].duplicate(true)
	var capped_calls:int=capped.route_calls
	for n in 10:hazard_tick(capped,false)
	assert(capped.collapse_sources[SOURCE].bursts==0 and capped.rubble_depth[FALL]==3 and capped.route_calls==capped_calls and capped.workers[0]==old)
	print("BRACE60_NEGATIVE_FIXTURE_OK old marker, equally costly only approach, hidden impact")
	var game=Game.instantiate();root.add_child(game);await process_frame;game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	for id in ["m05","m09"]:
		game.menu.mission_selected.emit(id);game.set_process(false);game._process(0.)
		var fresh:=Save.capture(id,game.sim);assert(fresh.state.resource_priority.get("observed_brace_route",false) and schema_ok(fresh),id)
		var prior:=fresh.duplicate(true);prior.state.resource_priority.erase("observed_brace_route");assert(schema_ok(prior),id+" #58")
		var older:=prior.duplicate(true);older.state.resource_priority.erase("personal_rubble_order");assert(schema_ok(older))
		older.state.resource_priority.erase("field_rubble_shovel");assert(schema_ok(older))
		for flaw in ["wrong_type","false","wrong_id","missing_personal","missing_shovel","typo"]:
			var invalid:=fresh.duplicate(true)
			match flaw:
				"wrong_type":invalid.state.resource_priority.observed_brace_route=1
				"false":invalid.state.resource_priority.observed_brace_route=false
				"wrong_id":invalid.mission_id="m03"
				"missing_personal":invalid.state.resource_priority.erase("personal_rubble_order")
				"missing_shovel":invalid.state.resource_priority.erase("field_rubble_shovel")
				"typo":invalid.state.resource_priority.erase("observed_brace_route");invalid.state.resource_priority["observed_brace_rout"]=true
			assert(not schema_ok(invalid),id+" "+flaw)
		# Real pending brace order, not a crafted campaign snapshot. Save
		# capture and disk restore retain that exact route, without a new
		# search from the restoring simulation's spy subclass.
		var actual=game.sim
		var candidate:Vector2i=actual.NONE
		for p in actual.revealed:
			if not actual._brace_valid(p):continue
			var reachable=true
			for worker in actual.workers:
				var route=actual._route(worker.cell,p,true,false,false,true,false,worker)
				if route==null or route.size()<2:reachable=false;break
			if reachable:candidate=p;break
		assert(candidate!=actual.NONE,id+" pending route target")
		actual.action_at(candidate,"reinforce")
		var index:int=actual.workers.find_custom(func(w):return w.state=="reinforcing" and w.target==candidate)
		assert(index>=0);actual.advance(Sim.STEP)
		var worker:Dictionary=actual.workers[index].duplicate(true)
		assert(worker.state=="reinforcing" and not worker.path.is_empty())
		var filename:String="user://brace60_"+id+".rrs"
		assert(Save.write_slot(id,actual,filename)==OK and actual.workers[index]==worker)
		var restored=RouteProbe.new()
		assert(Save.restore(restored,Save.read_slot(filename)) and restored.route_calls==0 and restored.workers[index]==worker and restored.elapsed_ticks==actual.elapsed_ticks)
		print("BRACE60_PENDING_DISK_OK ",id," unchanged exact route and zero restore-time path searches")
	print("BRACE60_SCHEMA_OK fresh M05/M09, #58 and older accepted, 12 malformed rejected");quit()

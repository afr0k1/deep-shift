extends "res://tests/selected_driller_hold_frontend_test.gd"
# Production M09: existing real hammer button and real H team order, no
# strict feature flags or altered map. Only a visibly observed collapse may
# reroute the remaining path. Two cold saves straddle the actual first fall.
const SLOPE:=Vector2i(8,12)
const LANDING:=Vector2i(7,13)
const BASE:=Vector2i(3,13)
const OLD_ROUTE:=[Vector2i(5,13),Vector2i(6,13),LANDING,Vector2i(7,12)]
const NEW_ROUTE:=[Vector2i(5,13),Vector2i(6,13),Vector2i(6,12),Vector2i(7,12)]
var actor:=0
var events:Array=[]
var highest:=0
var visited:Array=[]
var contact_tick:=-1

func observe_step(_phase:String,_frames:int):
	var s=g.sim
	var depth:int=s.rubble_depth.get(LANDING,0)
	if depth>highest:
		highest=depth;events.append([s.elapsed_ticks,s.workers[actor].cell,s.workers[actor].pos,s.workers[actor].path.duplicate()])
	var w:Dictionary=s.workers[actor]
	if visited.is_empty() or visited.back()!=w.cell:visited.append(w.cell)
	if contact_tick<0 and w.state=="reinforcing" and w.target==SLOPE and w.path.is_empty() and w.progress>0.:contact_tick=s.elapsed_ticks

func choose_move(i:int,p:Vector2i):
	assert(g.sim.cells[p]=="floor" and g.sim.revealed.has(p))
	await hold_click(i);await click_right(p)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==p)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(8,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and not s.strict_tools and not s.automatic_field_tools() and s.resource_priority.get("field_rubble_shovel",false) and s.active_worker_count()==3 and g.speed==1.0)
	var w:Dictionary=s.workers[actor]
	if "old" in a:
		# This is a genuine older #58 F5, taken after its real first fall,
		# not a current save edited to remove the new marker.
		assert(not s.resource_priority.has("observed_brace_route") and s.elapsed_ticks==96 and s.rubble_depth[LANDING]==1 and w.state=="reinforcing" and w.target==SLOPE and w.tools.has("hammer") and w.path==OLD_ROUTE)
		var historical:=Save.read_slot()
		assert(w.path==historical.state.workers[actor].path and w.pos==historical.state.workers[actor].pos)
		highest=1
		clock_until("old save keeps original promised brace route",func():return s.reinforced_walls.has(SLOPE),35.)
		assert(LANDING in visited and contact_tick==295 and s.elapsed_ticks==341 and events.map(func(ev):return ev[0])==[201,306] and s.rubble_depth[LANDING]==3 and s.collapse_sources[SLOPE].bursts==0 and w.tools.has("hammer"))
		print("FROZEN_OBSERVED_BRACE_HISTORIC_OK older real saved path still traverses rubble, no retroactive replan, contact295 brace341; three layers");quit();return
	assert(s.resource_priority.get("observed_brace_route",false))
	if "fresh" in a:
		assert(s.elapsed_ticks==0 and s.base==BASE and s.workers.all(func(k):return k.tools==["drill"]) and not s.rubble_depth.has(LANDING))
		assert(w.cell==Vector2i(3,12) and s.workers[1].cell==Vector2i(4,13) and s.workers[2].cell==Vector2i(3,14))
		var hazard:Dictionary=s.collapse_sources[SLOPE].duplicate(true)
		# Keep other miners honestly occupied through existing movement,
		# so actual H chooses the man who physically collects his hammer.
		await choose_move(1,Vector2i(1,2))
		await choose_move(2,Vector2i(7,1))
		await hold_click(actor)
		var hammer:Button=g.hud._miner_buttons["hammer"][0];assert(hammer.is_visible_in_tree() and not hammer.disabled)
		input_click(hammer.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(w.state=="fetching_tool" and w.tool_pending=="hammer" and not w.tools.has("hammer"))
		clock_until("actual old-game hammer button yields real hammer at Tool Store",func():return w.tools.has("hammer"),15.)
		assert(w.cell==BASE and w.state=="idle" and s.elapsed_ticks==49 and s.workers[1].state=="direct_move" and s.workers[2].state=="direct_move" and s.workers.filter(func(k):return k.tools.has("hammer")).size()==1)
		var old_air:float=s.oxygen_remaining;var fog:Dictionary=s.revealed.duplicate(true);var stock:=[s.ore,s.crystals,s.delivered_crystals]
		key(KEY_H);await click_map(SLOPE)
		assert(w.state=="reinforcing" and w.target==SLOPE and w.path==[Vector2i(4,13)]+OLD_ROUTE)
		assert(s.workers[1].state=="direct_move" and s.workers[2].state=="direct_move" and s.oxygen_remaining==old_air and s.revealed==fog and stock==[s.ore,s.crystals,s.delivered_crystals])
		clock_until("last actual tick before the first authored fall",func():return s.elapsed_ticks==95,12.)
		assert(events.is_empty() and not s.rubble_depth.has(LANDING) and w.cell==Vector2i(4,13) and w.path==OLD_ROUTE and w.path.front()==Vector2i(5,13) and w.pos!=Vector2(w.cell) and s.revealed.has(LANDING))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m09" and slot.state.resource_priority.get("observed_brace_route",false) and slot.state.workers[actor].target==SLOPE and slot.state.workers[actor].path==w.path and slot.state.workers[actor].pos==w.pos and slot.state.workers[actor].tools.has("hammer") and not slot.state.rubble_depth.has(LANDING) and slot.state.elapsed_ticks==95)
		print("FROZEN_OBSERVED_BRACE_BEFORE_OK actual non-strict H with hammer actor0, other walkers occupied, no anticipatory route change at95, physical edge ",w.pos," future ",w.path," hazard ",hazard);quit();return
	if "fall" in a:
		assert(s.elapsed_ticks==95 and not s.rubble_depth.has(LANDING) and w.state=="reinforcing" and w.target==SLOPE and w.path==OLD_ROUTE)
		var slot:=Save.read_slot();assert(w.path==slot.state.workers[actor].path and w.pos==slot.state.workers[actor].pos and s.elapsed_ticks==slot.state.elapsed_ticks)
		var before_cell:Vector2i=w.cell;var before_pos:Vector2=w.pos;var next:Vector2i=w.path.front()
		var others:Array=[s.workers[1].target,s.workers[2].target];var other_paths:Array=[s.workers[1].path.duplicate(),s.workers[2].path.duplicate()]
		var cash:=[s.ore,s.crystals,s.delivered_crystals]
		clock_until("first real visible fall changes only future brace route",func():return s.rubble_depth.get(LANDING,0)==1,3.)
		assert(s.elapsed_ticks==96 and events.size()==1 and w.cell==before_cell and w.pos.x>before_pos.x and w.pos.y==before_pos.y and w.pos.distance_to(before_pos)<.05 and w.path.front()==next and w.path==NEW_ROUTE and w.target==SLOPE and w.state=="reinforcing")
		assert(not w.path.has(LANDING) and w.tools==["drill","hammer"] and cash==[s.ore,s.crystals,s.delivered_crystals] and s.revealed.has(LANDING))
		assert(s.workers[1].target==others[0] and s.workers[2].target==others[1] and s.workers[1].state=="direct_move" and s.workers[2].state=="direct_move")
		for i in [1,2]:
			var now:Array=s.workers[i].path;var old_path:Array=other_paths[i-1]
			assert(now==old_path or now==old_path.slice(1))
		key(KEY_F5);var after:=Save.read_slot()
		assert(after.state.elapsed_ticks==96 and after.state.rubble_depth[LANDING]==1 and after.state.workers[actor].pos==w.pos and after.state.workers[actor].path==NEW_ROUTE and after.state.resource_priority.get("observed_brace_route",false))
		print("FROZEN_OBSERVED_BRACE_REPLAN_OK exact observed tick96; same current edge/actual position advancement, only dry future suffix replaces rubble, other workers' orders untouched; F5 after change ",w.path);quit();return
	assert("finish" in a and s.elapsed_ticks==96 and s.rubble_depth[LANDING]==1 and w.state=="reinforcing" and w.target==SLOPE and w.tools.has("hammer") and w.path==NEW_ROUTE)
	var slot:=Save.read_slot();assert(w.path==slot.state.workers[actor].path and w.pos==slot.state.workers[actor].pos)
	highest=1
	clock_until("same saved reinforcing owner takes dry alternative and completes brace",func():return s.reinforced_walls.has(SLOPE),35.)
	assert(w.tools.has("hammer") and w.state=="idle" and w.cell==Vector2i(7,12) and s.workers.filter(func(k):return k.tools.has("hammer")).size()==1)
	var braced:int=s.elapsed_ticks
	assert(not LANDING in visited and Vector2i(6,12) in visited and contact_tick in [235,236] and braced in [265,266],str([visited,contact_tick,braced]))
	clock_until("past third authored fall deadline",func():return s.elapsed_ticks>=330,8.)
	assert(events.map(func(ev):return ev[0])==[201] and s.rubble_depth[LANDING]==2 and s.collapse_sources[SLOPE].bursts==1 and s.oxygen_remaining>0. and not s.failed and s.elapsed_ticks==330)
	print("FROZEN_OBSERVED_BRACE_SAVED_TIMING_OK cold retained dry route, contact=",contact_tick," brace=",braced,"; actual falls96/201 only, prevented306, air=",s.oxygen_remaining," visited=",visited)
	key(KEY_1);await click_map(Vector2i(8,13));clock_until("first ordinary discovery after actual rerouting",func():return s.revealed.has(Vector2i(17,14)),65.)
	await click_map(Vector2i(17,14));clock_until("real expedition worker actually reaches abandoned transport",func():return s.finished,110.)
	assert(s.recovered_vehicle and s.workers.any(func(k):return k.cell==s.recover_cell) and not s.failed and s.oxygen_remaining>0.)
	print("FROZEN_OBSERVED_BRACE_CAMPAIGN_WIN_OK physical last collapse prevented, original recovery condition achieved; air=",s.oxygen_remaining," elapsed ticks=",s.elapsed_ticks);quit()

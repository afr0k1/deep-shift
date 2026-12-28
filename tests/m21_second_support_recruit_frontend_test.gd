extends "res://tests/m17_m19_standard_camera_routes.gd"
# Authentic M21 entry from earned campaign.cfg. All construction, power
# toggles, crew movement and requests use physical UI input.
const GAP:=Vector2i(2,8)
const AIR:=Vector2i(1,8)
const SECOND:=Vector2i(2,7)
const PAD:=Vector2i(1,9)
const ORE:=Vector2i(5,10)
func choose(i:int):
	key(KEY_F1);key(KEY_1)
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i) and g._selected_miner==i)
func direct(i:int,c:Vector2i):
	choose(i)
	var pt:=screen_cell(c)
	for look in 94:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		var proj:Vector2=g.world.cam.unproject_position(Vector3(c.x,.05,c.y))-Vector2(root.size)*.5
		if absf(proj.x)>225:key(KEY_RIGHT if proj.x>0 else KEY_LEFT)
		elif absf(proj.y)>125:key(KEY_DOWN if proj.y>0 else KEY_UP)
		else:key(KEY_Q)
		g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.position=pt;e.pressed=pressed;root.push_input(e,true)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c)
	clock_until("worker "+str(i)+" actual route to "+str(c),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==c,25.)
func tile(c:Vector2i,code:Key):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,code)
func switch_air(c:Vector2i,on:bool):
	tile(c,KEY_1);await process_frame
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled and g.sim.structures[c].powered!=on)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.structures[c].powered==on)
func clear_base():
	var s=g.sim
	assert(s.rubble_depth[GAP]==2 and s.active_worker_count()==7 and s.oxygen_remaining==80. and is_equal_approx(s.oxygen_rate(),-1.))
	assert(not s.structures[AIR].powered and not s.structures[PAD].powered)
	tile(GAP,KEY_1)
	clock_until("one actual shovel fetch",func():return s.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),4.)
	assert(s.rubble_depth[GAP]==2 and s.workers.all(func(w):return not w.tools.has("shovel")))
	clock_until("physical shovel clears both original layers",func():return s.cells[GAP]=="floor",25.)
	assert(not s.structures[AIR].powered and s.workers.filter(func(w):return w.tools.has("shovel")).size()==1)
	for i in s.workers.size():
		if s.workers[i].cell==GAP:
			direct(i,Vector2i(1,10));break
	tile(GAP,KEY_2)
	assert(s.roads[GAP] and s.structures[AIR].powered and s.structures[PAD].powered and is_equal_approx(s.oxygen_rate(),3./7.) and s.oxygen_remaining<80.)
	print("M21_65_RECONNECTED genuine shovel/road; air=",s.oxygen_remaining," rate=",s.oxygen_rate()," ore=",s.ore)
	var stock:int=s.ore;tile(ORE,KEY_1)
	clock_until("real mined ore delivered",func():return s.ore>stock,15.)
	assert(s.ore==stock+1)
func build_second():
	var s=g.sim
	for i in s.workers.size():
		if s.workers[i].cell==SECOND:direct(i,Vector2i(1,10))
	var cost:Array=[s.ore,s.crystals]
	tile(SECOND,KEY_5);assert(s.structures.get(SECOND,{}).get("powered",false) and s.structures[SECOND].kind=="support_station")
	assert([s.ore,s.crystals]==[cost[0]-2,cost[1]-1])
	print("M21_65_SECOND_STATION actual compact support at ",SECOND," cost=",cost,"→",[s.ore,s.crystals]," air=",s.oxygen_remaining)
func old_refusal():
	var s=g.sim
	assert(s.active_worker_count()==7 and not s.reinforcements_enabled and s.structures[AIR].powered and s.structures[SECOND].powered)
	for port in [s.base,PAD]:
		assert(s._reinforcement_port_powered(port))
		tile(port,KEY_1);g._process(0.)
		assert(not g.hud._main_recruit_button.is_visible_in_tree() and not g.hud._reinforcement_button.is_visible_in_tree(),str(port))
	# Existing public command boundary also refuses without the feature.
	var before:Array=[s.workers.duplicate(true),s.crystals,s.ore,s.oxygen_remaining,s.elapsed_ticks]
	g.hud.main_reinforcement_requested.emit();g._process(0.)
	assert(s.pending_reinforcement.is_empty() and before==[s.workers,s.crystals,s.ore,s.oxygen_remaining,s.elapsed_ticks])
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m21" and not slot.state.reinforcements_enabled and slot.state.pending_reinforcement.is_empty())
	print("M21_65_HISTORIC_NO_RECRUIT_OK seven real, both paid supports, powered ports, no main/context control")
func advance_exact(n:int):
	var start:int=g.sim.elapsed_ticks
	clock_until("hold "+str(n)+" simulation ticks",func():return g.sim.elapsed_ticks-start>=n,15.)
	assert(g.sim.elapsed_ticks-start==n)
func check_rate(rate:float,n:=30):
	var s=g.sim;var before:float=s.oxygen_remaining
	assert(is_equal_approx(s.oxygen_rate(),rate),str([s.oxygen_remaining,s.oxygen_rate(),rate]))
	advance_exact(n)
	assert(is_equal_approx(s.oxygen_remaining-before,rate*float(n)/30.),str([before,s.oxygen_remaining,rate]))
func request_one()->Vector2i:
	key(KEY_1);g._process(0.)
	var s=g.sim;var b:Button=g.hud._main_recruit_button
	assert(b.is_visible_in_tree() and not b.disabled and s.pending_reinforcement.is_empty())
	var count:int=s.active_worker_count();var cost:Array=[s.ore,s.crystals]
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.active_worker_count()==count and not s.pending_reinforcement.is_empty() and cost==[s.ore,s.crystals])
	return s.pending_reinforcement.cell
func up_to_ten():
	var s=g.sim;assert(s.reinforcement_capacity()==10 and s.active_worker_count()==7)
	for i in 3:
		var port:Vector2i=await request_one();var bay:Vector2i=s._reinforcement_bay(port)
		assert(bay!=s.NONE)
		var count:int=s.active_worker_count()
		clock_until("real reinforcement "+str(count+1),func():return s.active_worker_count()==count+1,5.)
		assert(s.workers.size()==count+1 and s.workers[count].cell==bay and s.pending_reinforcement.is_empty())
		direct(count,[Vector2i(5,7),Vector2i(6,7),Vector2i(5,9)][i])
	assert(s.active_worker_count()==10 and s.reinforcement_capacity()==10 and is_zero_approx(s.oxygen_rate()))
	key(KEY_1);g._process(0.)
	var b:Button=g.hud._main_recruit_button
	assert(b.is_visible_in_tree() and b.disabled and s.pending_reinforcement.is_empty())
	g.hud.main_reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty() and s.active_worker_count()==10)
	print("M21_65_ONE_SUPPORT_TEN_OK native 7→10, available ports, real cap")
func fresh_second():
	var s=g.sim;await clear_base();await up_to_ten()
	# Leave meaningful air headroom before the second station starts refilling.
	await switch_air(AIR,false);check_rate(-10./7.,90)
	await switch_air(AIR,true);check_rate(0.)
	await build_second();assert(s.reinforcement_capacity()==20 and is_equal_approx(s.oxygen_rate(),10./7.))
	var port:Vector2i=await request_one();assert(s._reinforcement_bay(port)!=s.NONE and s.active_worker_count()==10)
	advance_exact(6);assert(s.active_worker_count()==10 and s.pending_reinforcement.remaining<1.2 and s.pending_reinforcement.remaining>0.)
	await switch_air(SECOND,false)
	assert(s.reinforcement_capacity()==10 and s.active_worker_count()==10 and is_zero_approx(s.oxygen_rate()))
	var pending:Dictionary=s.pending_reinforcement.duplicate(true)
	check_rate(0.);assert(s.pending_reinforcement==pending and s.active_worker_count()==10)
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m21" and slot.state.pending_reinforcement==pending and slot.state.workers.size()==10 and not slot.state.structures[SECOND].powered and slot.state.resource_priority.air_raiders_port)
	print("M21_65_SECOND_PENDING_F5_OK cap20→10 freezes actual eleventh incoming, remaining=",pending.remaining," air=",s.oxygen_remaining)
func cold_second():
	var s=g.sim;var saved:=Save.read_slot()
	assert(s.resource_priority.get("air_raiders_port",false) and s.active_worker_count()==10 and s.workers.size()==10 and s.pending_reinforcement==saved.state.pending_reinforcement and s.structures[AIR].powered and not s.structures[SECOND].powered)
	assert(s.reinforcement_capacity()==10 and s.oxygen_remaining==saved.state.oxygen_remaining)
	var pending:Dictionary=s.pending_reinforcement.duplicate(true)
	check_rate(0.);assert(s.pending_reinforcement==pending and s.active_worker_count()==10)
	await switch_air(SECOND,true)
	assert(s.reinforcement_capacity()==20 and is_equal_approx(s.oxygen_rate(),10./7.))
	var port:Vector2i=pending.cell;var bay:Vector2i=s._reinforcement_bay(port);assert(bay!=s.NONE)
	var start:int=s.elapsed_ticks;var cost:Array=[s.ore,s.crystals]
	# The normal timed ice monster remains live. Attribute a concurrent
	# stored crystal loss exactly to its powered-structure crunch, not to the free arrival.
	var losses:Array=[]
	var on_crunch:=func(cue,where):if cue=="monster_crunch" and s.structures.has(where) and s.crystals==cost[1]-losses.size()-1:losses.append(where)
	s.creature_audio_event.connect(on_crunch)
	clock_until("same cold pending eleventh physical arrival",func():return s.active_worker_count()==11,5.)
	s.creature_audio_event.disconnect(on_crunch)
	assert(s.elapsed_ticks-start==roundi(pending.remaining*30.) and s.workers.size()==11 and s.workers[10].cell==bay and s.pending_reinforcement.is_empty())
	assert([s.ore,s.crystals]==[cost[0],cost[1]-losses.size()],str([cost,s.ore,s.crystals,losses]))
	print("M21_65_ARRIVAL_NO_CHARGE actual ice monster stock losses=",losses)
	check_rate(9./7.)
	await switch_air(SECOND,false);assert(s.reinforcement_capacity()==10 and s.active_worker_count()==11);check_rate(-1./7.)
	await switch_air(AIR,false);check_rate(-11./7.)
	await switch_air(SECOND,true);check_rate(-1./7.)
	await switch_air(AIR,true);check_rate(9./7.)
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.state.workers.size()==11 and slot.state.pending_reinforcement.is_empty() and slot.state.structures[AIR].powered and slot.state.structures[SECOND].powered)
	print("M21_65_ELEVEN_COLD_OK second Support permits eleventh at ",bay," actual rates +9/7,-1/7,-11/7,-1/7,+9/7, no free stock")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "baseline" in a or "fresh" in a:
		assert(Campaign.entry("m21",g.completed).unlocked);await launch_row(20,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m21")
		if "baseline" in a:
			assert(not g.sim.reinforcements_enabled);await clear_base();await build_second();old_refusal();quit();return
		assert(g.sim.reinforcements_enabled and g.sim.resource_priority.get("air_raiders_port",false))
		await fresh_second();quit();return
	assert("old" in a or "cold" in a)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m21")
	if "old" in a:old_refusal();quit();return
	await cold_second();quit()

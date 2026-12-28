extends "res://tests/m21_voluntary_air_frontend_test.gd"
# Genuine earned M21, existing air network, real paid parked Scout, safety
# return of a named qualified worker, replacement at a powered port, and
# no phantom air, stock, actor/vehicle identity or deliveries.
const GAP:=Vector2i(2,8)
const PAD:=Vector2i(1,9)
const SUPPORT:=Vector2i(1,8)
const M21_REPLACE_NAME:="Резерв"
func no_auto(v:bool):
	if g.sim.auto_collect==v:return
	if not g.hud._auto_button.is_visible_in_tree():
		input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree())
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.auto_collect==v)
func point(c:Vector2i,k:=KEY_1,required:=true):
	key(k)
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	for orbit in 12:
		var at:=screen_cell(c)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):
			cell(c,k);return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(not required,"No visible actual tile "+str(c))
func pick(i:int):
	key(KEY_1)
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(select_worker(i) and g._selected_miner==i)
func actual_move(i:int,c:Vector2i):
	pick(i)
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var at:=screen_cell(c)
	for orbit in 12:
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(c)
	assert(at.is_finite() and not g.world._is_crew_pointer_blocked(at))
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c)
	clock_until("worker "+str(i)+" actual movement to "+str(c),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==c,25.)
func toggle_support():
	point(SUPPORT);await process_frame
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
func request_pad_hull():
	key(KEY_1)
	input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_tunnel"][0]
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="vehicle_empty_tunnel")
	g.world.focus_cell(PAD,8.,-.7);g.world.render(g.sim,0.)
	var at:=screen_cell(PAD)
	for i in 12:
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(PAD)
	assert(at.is_finite() and not g.world._is_crew_pointer_blocked(at))
	input_click(at);g._process(0.);await process_frame
func receipt_snap()->Array:
	return [g.sim.ore,g.sim.crystals,g.sim.delivered_crystals,g.sim.parked_vehicles.duplicate(true)]
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_row(20,true);g.set_process(false);g._process(0.)
		var s=g.sim
		assert(g.current_id=="m21" and s.oxygen_economy and s.voluntary_evacuation_enabled() and s.reinforcements_enabled and s.active_worker_count()==7 and s.oxygen_remaining==80.)
		assert(not s.structures[SUPPORT].powered and is_equal_approx(s.oxygen_rate(),-1.))
		await no_auto(false)
		point(GAP)
		clock_until("actual shovel retrieval for disconnected network",func():return s.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),15.)
		clock_until("genuine two rubble layers cleared",func():return s.cells[GAP]=="floor",30.)
		assert(s.oxygen_remaining<80. and s.workers.any(func(w):return w.tools.has("shovel")))
		point(GAP,KEY_2);assert(s.roads.get(GAP,false) and s.structures[PAD].powered and s.structures[SUPPORT].powered and s.reinforcement_capacity()==10 and is_equal_approx(s.oxygen_rate(),3./7.))
		var restored_tick:int=s.elapsed_ticks;var restored_air:float=s.oxygen_remaining
		point(PAD,KEY_7);assert(s.structures[PAD].level==2)
		var stock:Array=receipt_snap();await request_pad_hull()
		assert(s.parked_vehicles.size()==1 and s.crystals==stock[1]-3 and s.ore==stock[0] and s.active_worker_count()==7)
		var hull:Vector2i=s.parked_vehicles.keys()[0]
		assert(s.parked_vehicles[hull].kind=="tunnel_scout" and s.parked_vehicles[hull].vehicle_paid_crystals==3 and s.parked_vehicles[hull].get("independent_driver",false))
		pick(0);await upgrade(0)
		clock_until("real selected worker finishes first belt course",func():return s.workers[0].belt_level==1 and s.workers[0].state=="idle",20.)
		pick(0);await open_name(0)
		for j in M21_REPLACE_NAME.length():dialog_key(KEY_NONE,M21_REPLACE_NAME.unicode_at(j))
		dialog_key(KEY_ENTER);await process_frame;await process_frame
		assert(g._worker_names.get(0)==M21_REPLACE_NAME)
		# Natural air accounting below the ceiling: a real power-off pause
		# consumes reserve; switching back never grants any immediate air.
		await toggle_support();assert(not s.structures[SUPPORT].powered and is_equal_approx(s.oxygen_rate(),-1.))
		var air:float=s.oxygen_remaining;var begin:int=s.elapsed_ticks
		clock_until("six actual seconds of original seven-person air use",func():return s.elapsed_ticks-begin>=180,12.)
		assert(is_equal_approx(air-s.oxygen_remaining,6.))
		air=s.oxygen_remaining;await toggle_support();assert(s.structures[SUPPORT].powered and s.oxygen_remaining==air and is_equal_approx(s.oxygen_rate(),3./7.))
		# Leave a real mining job active on a different worker at departure.
		# A paid hull stays parked and no new pilot is invented.
		point(Vector2i(10,6))
		clock_until("other worker actually engaged at north gate",func():return s.workers.any(func(w):return w.state=="digging" and w.target==Vector2i(10,6)),25.)
		var miner:int=s.workers.find_custom(func(w):return w.state=="digging" and w.target==Vector2i(10,6))
		assert(miner>0 and s.workers[0].state=="idle")
		pick(0);var others:Array=s.workers.slice(1).duplicate(true);var before:Array=receipt_snap();var tick:int=s.elapsed_ticks;air=s.oxygen_remaining
		await open_departure(0);await dialog_decision(false)
		assert(s.active_worker_count()==7 and s.workers.slice(1)==others and receipt_snap()==before and s.elapsed_ticks==tick and s.oxygen_remaining==air)
		pick(0);await open_departure(0);await dialog_decision(true)
		assert(s.active_worker_count()==6 and s.workers.size()==7 and s.workers[0].state=="evacuated" and s.workers[0].belt_level==1 and g.crew_service.safe.get(0)==true and not g.world.miners[0].visible and g._worker_names[0]==M21_REPLACE_NAME)
		assert(s.workers.slice(1)==others and receipt_snap()==before and s.elapsed_ticks==tick and s.oxygen_remaining==air and is_equal_approx(s.oxygen_rate(),4./7.))
		var port:Vector2i=s.base
		if s._reinforcement_bay(port)==Vector2i(-1,-1):port=PAD
		var bay:Vector2i=s._reinforcement_bay(port)
		assert(bay!=Vector2i(-1,-1) and s._reinforcement_port_powered(port))
		point(port);await process_frame
		var button:Button=g.hud._reinforcement_button;assert(button.is_visible_in_tree() and not button.disabled)
		input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.pending_reinforcement.cell==port and s.pending_reinforcement.remaining>0. and s.active_worker_count()==6 and s.workers.size()==7 and receipt_snap()==before and s.oxygen_remaining==air)
		var start:int=s.elapsed_ticks
		clock_until("pending replacement air uses six, not seven",func():return s.elapsed_ticks-start>=6,4.)
		assert(s.active_worker_count()==6 and s.pending_reinforcement.remaining>0. and is_equal_approx(s.oxygen_remaining-air,6./30.*4./7.) and receipt_snap()==before)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m21" and slot.state.pending_reinforcement==s.pending_reinforcement and slot.state.workers==s.workers and slot.state.parked_vehicles==s.parked_vehicles and slot.service.safe[0])
		print("M21_PORT_REPLACEMENT_PENDING_OK restored tick=",restored_tick," air=",restored_air," departed=0 active6 mining actor=",miner," port=",port," bay=",bay," paid hull=",hull," stock=",before," pending=",s.pending_reinforcement," tick=",s.elapsed_ticks);quit();return
	assert("cold" in a)
	var slot:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim
	assert(g.current_id=="m21" and s.reinforcements_enabled and s.active_worker_count()==6 and s.workers.size()==7 and s.workers==slot.state.workers and s.elapsed_ticks==slot.state.elapsed_ticks and s.oxygen_remaining==slot.state.oxygen_remaining and s.pending_reinforcement==slot.state.pending_reinforcement and s.parked_vehicles==slot.state.parked_vehicles)
	assert(s.workers[0].state=="evacuated" and g._worker_names[0]==M21_REPLACE_NAME and g.crew_service.safe[0] and not g.world.miners[0].visible)
	var stock:Array=receipt_snap();var port:Vector2i=s.pending_reinforcement.cell
	var air:float=s.oxygen_remaining;var tick:int=s.elapsed_ticks;var seen:=[]
	var arrival_watch:=func(p,b,i):seen.append([p,b,i,g.sim.elapsed_ticks])
	s.reinforcement_arrived.connect(arrival_watch)
	clock_until("one actual replacement through powered port",func():return s.active_worker_count()==7 and s.workers.size()==8,10.)
	s.reinforcement_arrived.disconnect(arrival_watch)
	assert(seen.size()==1 and seen[0][0]==port and seen[0][2]==7 and s.pending_reinforcement.is_empty() and s.workers[0].state=="evacuated" and s.workers[7].cell==seen[0][1] and g.world.miners[7].visible and not g.world.miners[0].visible and g._worker_names.get(7,"")!=M21_REPLACE_NAME)
	assert(g.crew_service.assigned.get(7,"")!=M21_ID and g.crew_service.safe[0] and receipt_snap()==stock)
	assert(is_equal_approx(s.oxygen_remaining-air,float(s.elapsed_ticks-tick)*4./210.) and is_equal_approx(s.oxygen_rate(),3./7.))
	air=s.oxygen_remaining;tick=s.elapsed_ticks
	clock_until("actual replacement counts in next oxygen ticks",func():return s.elapsed_ticks-tick>=30,5.)
	assert(is_equal_approx(s.oxygen_remaining-air,3./7.) and receipt_snap()==stock)
	key(KEY_F5);var arrived:=Save.read_slot()
	assert(arrived.state.workers.size()==8 and arrived.state.workers[0].state=="evacuated" and arrived.state.parked_vehicles==s.parked_vehicles and arrived.state.pending_reinforcement.is_empty())
	print("M21_PORT_REPLACEMENT_COLD_OK replacement=",seen," distinct from safely departed index0, air before=",air," after=",s.oxygen_remaining," stock/hull unchanged")
	if "win" in a:await finish_m21()
	g._show_menu();g.queue_free();await process_frame;await process_frame
	quit()

func finish_m21():
	var s=g.sim
	await no_auto(true)
	for c in [Vector2i(10,6),Vector2i(21,3)]:
		if s.cells[c] not in ["floor","rubble"] and not s.queued.has(c):point(c)
		clock_until("original actual gate "+str(c),func():return s.cells[c] in ["floor","rubble"],55.)
	var near:=false
	for wave in 160:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if s.cells[c]=="crystal" and c not in s.queued and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(s.base)<b.distance_squared_to(s.base))
		for c in choices.slice(0,maxi(0,8-s.queued.size())):point(c,KEY_1,false)
		for f in 110:
			if s.finished or s.failed:break
			g._process(1./30.);frame+=1
			if not near and s.crystals==39:
				assert(not s.finished and not g.hud._victory.visible and s.oxygen_remaining>0.)
				near=true;key(KEY_F5);var last:=Save.read_slot();assert(last.state.crystals==39)
	assert(s.finished and not s.failed and s.crystals==40 and near and s.active_worker_count()==7 and s.workers.size()==8 and s.structures[SUPPORT].powered and s.oxygen_remaining>0. and s.parked_vehicles.size()==1 and s.workers[0].state=="evacuated")
	print("M21_PORT_REPLACEMENT_REAL_WIN_OK physical 39→40 stock, active7 of 8 retained identities, paid parked hull unchanged, air=",s.oxygen_remaining," delivered=",s.delivered_crystals," tick=",s.elapsed_ticks)

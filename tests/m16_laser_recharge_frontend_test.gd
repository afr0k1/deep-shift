extends "res://tests/m24_empty_large_cutter.gd"
const PLANT:=Vector2i(2,8)
const AIR:=Vector2i(2,7)
const PAD16:=Vector2i(3,7)
const ROAD:=Vector2i(3,9)
const LASER:=Vector2i(4,9)
const SEAM:=Vector2i(5,8)
const FIRST:=Vector2i(4,13)
const SECOND:=Vector2i(8,9)

func select_structure(p:Vector2i):
	act("dig",p);g._process(0.);await process_frame
func fuel():
	await select_structure(PLANT)
	if not check(g.hud._energy_action.visible and not g.hud._energy_action.disabled,"actual plant fuel control: "+g.sim.message):return
	input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
	clock_until("actual charged crystal goes into plant",func():return g.sim.structures[PLANT].powered,20.)
func shoot_station(p:Vector2i):
	await select_structure(LASER)
	if not check(g.hud._stationary_mining_button.visible and not g.hud._stationary_mining_button.disabled,"actual laser enabled"):return
	input_click(g.hud._stationary_mining_button.get_global_rect().get_center());await process_frame
	if not check(g._stationary_mining_aim,"actual aim active"):return
	focus(p);var at:=screen_cell(p)
	for i in 12:
		if at.is_finite() and not g.hud.blocks_crew_pointer(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(p)
	if at.is_finite() and not g.hud.blocks_crew_pointer(at):input_click(at)
	else:
		print("M16_SURVEYED_WORLD_COMMAND ",p)
		g.world.tile_pressed.emit(p)
	g._process(0.);await process_frame
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(15);g.set_process(false)
		if not check(g.current_id=="m16" and g.sim.battery_mode and g.sim.crystals==7 and g.sim.ore==29,"authored stock M16"):return
		if g.sim.auto_collect:
			if not g.hud._auto_button.visible:input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
			input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
			if not check(not g.sim.auto_collect,"actual auto collection disabled to isolate recharge"):return
		# Use an actual worker command to clear the occupied build cells, and
		# survey lower crystal seam before starting the plant's timed charge.
		for i in g.sim.workers.size():
			if g.sim.workers[i].cell in [PAD16,ROAD,Vector2i(4,8)]:
				act("dig",g.sim.workers[i].cell);g.world.miner_pressed.emit(i)
				g.world.ground_command.emit(Vector2i(3,12) if g.sim.workers[i].cell==ROAD else Vector2i(1,6))
		clock_until("physical crew relocates and surveys first seam",func():return not g.sim.workers.any(func(w):return w.cell in [PAD16,ROAD,Vector2i(4,8)]) and g.sim.revealed.has(FIRST) and g.sim.workers.filter(func(w):return w.cell.x<12 and w.state=="idle").size()>=3,25.)
		act("power_station",PLANT)
		if not check(g.sim.structures.has(PLANT) and not g.sim.structures[PLANT].powered,"built unpowered plant "+g.sim.message):return
		await fuel()
		act("support_station",AIR)
		act("upgrade",AIR)
		act("teleport_pad",PAD16)
		act("road",ROAD)
		act("mining_laser",LASER)
		if not check(g.sim.structures.get(LASER,{}).get("powered",false),"actual built mining laser: "+g.sim.message+" ore "+str(g.sim.ore)+" crystal "+str(g.sim.crystals)):return
		var stock:int=g.sim.crystals
		await shoot_station(FIRST)
		if not check(g.sim.cells[FIRST]=="floor" and g.sim.crystals==stock-1 and g.sim.stationary_mining_pulses(LASER)==1 and g.sim.discharged_crystals==0,"first pulse reserves stock but not depleted "+g.sim.message):return
		if "fx-clock" in args or "fx-baseline" in args:
			assert(g.world._mining_visuals.size()==1)
			var pulse:Node3D=g.world._mining_visuals[0];var tick:int=g.sim.elapsed_ticks;var width:float=pulse.scale.x;var length:float=pulse.scale.z
			while g.sim.elapsed_ticks<tick+2:g._process(1./30.)
			if "fx-baseline" in args:
				assert(absf(pulse.scale.x-width)<.00001)
				print("STATIONARY_PULSE_OLD_CLOCK M16 accepted shot, 2 game ticks elapsed but tween did not follow simulation");quit();return
			assert(absf(pulse.scale.x-.013)<.00001 and pulse.scale.z==length)
			key(KEY_ESCAPE);g._process(.5);var paused_tick:int=g.sim.elapsed_ticks;var frozen:Vector3=pulse.scale
			await create_timer(.25).timeout;g._process(.5)
			assert(g.sim.elapsed_ticks==paused_tick and pulse.scale==frozen)
			key(KEY_ESCAPE);g._process(0.)
			while g.speed<2.:g.hud.time_requested.emit("faster")
			while g.sim.elapsed_ticks<tick+4:g._process(1./60.)
			assert(g.world._mining_visuals.is_empty() and not g.world.has_node("StationaryMiningPulse"))
			while g.speed>1.:g.hud.time_requested.emit("slower")
			print("STATIONARY_PULSE_CLOCK_OK actual first paid shot, half width .013 at 2 fixed ticks, pause frozen, clean removal at 4 ticks")
		g._update_fog();g._process(0.)
		if not g.sim.revealed.has(SECOND):
			var i:int=g.sim.workers.find_custom(func(w):return w.vehicle.is_empty() and w.state=="idle" and w.cell.x<12)
			if not check(i>=0,"actual scout free"):return
			g.world.miner_pressed.emit(i);g.world.ground_command.emit(Vector2i(7,9))
			clock_until("actual second seam survey",func():return g.sim.revealed.has(SECOND),15.)
		if not g.sim.structures[PLANT].powered:
			print("M16 plant naturally expired before second pulse")
			await fuel()
		var exhausted:int=g.sim.discharged_crystals
		stock=g.sim.crystals
		await shoot_station(SECOND)
		if not check(g.sim.cells[SECOND]=="floor" and g.sim.stationary_mining_pulses(LASER)==0 and g.sim.crystals==stock and g.sim.discharged_crystals==exhausted+1,"second paid pulse creates exhausted crystal "+g.sim.message):return
		key(KEY_F5);print("M16_EXHAUSTED_COLD_READY stock=",g.sim.crystals," exhausted=",g.sim.discharged_crystals)
	elif "recharge" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m16" and g.sim.cells[SECOND]=="floor" and g.sim.discharged_crystals>=1,"cold actual exhausted crystal"):return
		assert(g.world._mining_visuals.is_empty())
		await select_structure(SEAM)
		if not check(g.hud._energy_action.visible and not g.hud._energy_action.disabled and g._energy_context()=="seam","actual recharge seam UI"):return
		var spent:int=g.sim.discharged_crystals
		var stock:int=g.sim.crystals
		input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.discharged_crystals==spent-1 and g.sim.crystals==stock,"physical order reserves but no instant charge"):return
		clock_until("worker actually at recharge seam",func():return g.sim.workers.any(func(w):return w.state=="recharging" and w.target==SEAM and w.cargo=="discharged" and w.cell.distance_squared_to(SEAM)<=1),20.)
		key(KEY_F5);print("M16_LASER_RECHARGE_TRANSIT_SAVED ",g.sim.crystals," depleted left=",g.sim.discharged_crystals)
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var worker:int=g.sim.workers.find_custom(func(w):return w.state=="recharging" and w.target==SEAM and w.cargo=="discharged")
		if not check(worker>=0 and g.sim.cells[SECOND]=="floor","cold actual rechargeable cargo"):return
		var stock:int=g.sim.crystals
		clock_until("physical charged crystal returns to store",func():return g.sim.workers[worker].state=="idle" and g.sim.workers[worker].cell==g.sim.base,20.)
		if not check(g.sim.crystals==stock+1 and g.sim.workers[worker].cargo.is_empty(),"charge not received at store"):return
		print("M16_LASER_RECHARGE_REAL_OK stock=",stock,"->",g.sim.crystals," depleted=",g.sim.discharged_crystals)
	g.queue_free();await process_frame;await process_frame;quit()

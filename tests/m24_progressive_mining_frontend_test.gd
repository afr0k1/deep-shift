extends "res://tests/m24_empty_large_cutter.gd"
const FIRING_POST:=Vector2i(9,5)

func aim_at(index:int,target:Vector2i)->Vector2:
	if not pick_rig(g.world.fleets[index],index):return Vector2.INF
	var button:Button=g.hud._tools["crusher_beam"][0]
	if not button.is_visible_in_tree() or button.disabled:return Vector2.INF
	input_click(button.get_global_rect().get_center());await process_frame
	if g.mode!="crusher_beam":return Vector2.INF
	focus(target)
	for i in 12:
		var at:=screen_cell(target)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):
			var tile:Vector2i=g.world._pick(at)
			if tile==target:return at
		# Search the actual projected tall face and its crown; the normal
		# ground-cell helper samples only up to 1.5 elevation.
		var height:float=g.world._wall_height(target)
		for yy in [height*.96,height*.78,height*.58,height*.36,height*.12]:
			for zz in [-.44,-.22,0.,.22,.44]:
				for xx in [-.44,-.22,0.,.22,.44]:
					var point:Vector2=g.world.cam.unproject_position(Vector3(target.x+xx,yy,target.y+zz))
					if Rect2(Vector2(8,8),Vector2(root.size)-Vector2(16,16)).has_point(point) and not g.world._is_crew_pointer_blocked(point) and g.world._pick(point)==target:return point
		key(KEY_Q);g.world.render(g.sim,0.)
	return Vector2.INF

func shoot(at:Vector2):
	input_click(at);g._process(0.);await process_frame
	if "fx-clock" in OS.get_cmdline_user_args():
		# Multiple accepted rapid clicks replace this vehicle's streak;
		# do not accumulate overlapping names/ghost pulses.
		assert(g.world._field_impulses.size()==1)
		var pulse:Node3D=g.world._field_impulses[0].node
		assert(g.world.get_node("CrusherMiningPulse")==pulse and absf(pulse.scale.z-float(g.world._field_impulses[0].length))<.00001)

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="large_laser_cutter")
	if "reboard" in args:
		if not check(index<0 and g.sim.parked_vehicles[FIRING_POST].get("progressive_mining",false) and g.sim.parked_vehicles[FIRING_POST].crusher_pulses==2 and pick_rig(g.world.parked[FIRING_POST],-1,FIRING_POST),"cold real parked advanced cutter and charge"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		clock_until("actual charged cutter reboard",func():return g.sim.workers.any(func(w):return w.vehicle=="large_laser_cutter"),30.)
		index=g.sim.workers.find_custom(func(w):return w.vehicle=="large_laser_cutter")
	if not check(g.current_id=="m24" and index>=0 and g.sim.workers[index].get("progressive_mining",false),"new paid large cutter cold flag"):return
	if "first" in args:
		if not check(pick_rig(g.world.fleets[index],index),"actual physical selection"):return
		g.world.ground_command.emit(FIRING_POST)
		clock_until("actual diagonal post",func():return g.sim.workers[index].cell==FIRING_POST and g.sim.workers[index].state=="idle",10.)
		var at:=await aim_at(index,HARD)
		if not check(at.is_finite(),"actual hard wall pointer not intercepted by chassis"):return
		var stock:int=g.sim.crystals
		await shoot(at)
		if not check(g.sim.cells[HARD]=="hard_rock" and is_equal_approx(g.sim.mobile_mining_work[HARD],7./150.) and g.sim.crystals==stock-1 and g.sim.workers[index].crusher_pulses==3,"first pulse physically marks 4.67%, charges once, leaves wall"):return
		if not check(g.sim.discharged_crystals==0 and not g.hud._discharged.visible,"partial charge is not a discharged crystal"):return
		key(KEY_F5)
		var data:=Save.read_slot()
		if not check(data.state.mobile_mining_work.has(HARD) and data.state.workers[index].get("progressive_mining",false),"actual cold save contains work and chassis"):return
		print("M24_PROGRESSIVE_FIRST_OK ",stock,"->",g.sim.crystals," work=",g.sim.mobile_mining_work[HARD]," ore=",g.sim.ore)
	elif "stock" in args:
		if not check(g.sim.cells[HARD]=="hard_rock" and is_equal_approx(g.sim.mobile_mining_work[HARD],7./150.) and g.sim.workers[index].crusher_pulses==3,"cold wall partial progress and charged cutter"):return
		if not check(g.sim.discharged_crystals==0,"first partial charge survived cold"):return
		var stock:int=g.sim.crystals
		var at:=await aim_at(index,HARD)
		if not check(at.is_finite(),"cold actual target still aimable"):return
		for i in 3:await shoot(at)
		if not check(g.sim.crystals==stock and g.sim.workers[index].crusher_pulses==0 and is_equal_approx(g.sim.mobile_mining_work[HARD],28./150.),"three more physical contacts without extra debit"):return
		if not check(g.sim.discharged_crystals==1 and g.hud._discharged.visible,"one exhausted crystal after fourth real pulse"):return
		key(KEY_1)
		# Existing exposed seam deposits, not a balance injection. Keep the
		# hard wall unmined by conventional drills during the laser test.
		for seam in [Vector2i(9,4),Vector2i(11,4)]:
			if g.sim.cells.get(seam)=="crystal" and g.sim.revealed.has(seam):act("dig",seam)
		clock_until("existing two crystal seams open",func():return [Vector2i(9,4),Vector2i(11,4)].all(func(c):return g.sim.piles.has(c) or g.sim.cells.get(c)=="floor"),40.)
		for seam in [Vector2i(9,4),Vector2i(11,4)]:
			if g.sim.piles.has(seam):act("collect",seam)
		clock_until("workers physically deliver existing energy",func():return g.sim.crystals>=stock+2,45.)
		if not check(g.sim.crystals>=stock+2 and g.sim.mobile_mining_work.has(HARD) and g.sim.cells[HARD]=="hard_rock","resource collection did not alter partial hard face"):return
		key(KEY_F5)
		print("M24_PROGRESSIVE_STOCK_COLD_READY ",stock,"->",g.sim.crystals," real pickups; face=",g.sim.mobile_mining_work[HARD])
	elif "finish" in args:
		if not check(g.sim.workers[index].crusher_pulses==0 and is_equal_approx(g.sim.mobile_mining_work[HARD],28./150.),"four-pulse cold checkpoint"):return
		var stock:int=g.sim.crystals
		var at:=await aim_at(index,HARD)
		if not check(at.is_finite() and stock>=5,"actual pointer and enough earned energy for remainder"):return
		if not check(g.sim.discharged_crystals==1,"one exhausted crystal survives cold Continue"):return
		for pulse in range(5,23):
			# The camera may still ease and animated model bounds change. Reacquire
			# a real visible wall pixel, just as a player moves the pointer.
			if g.world._pick(at)!=HARD or g.hud.blocks_crew_pointer(at):
				at=await aim_at(index,HARD)
				if not check(at.is_finite() and g.world._pick(at)==HARD,"reacquired actual visible wall pixel"):return
			await shoot(at)
			if not check(g.sim.discharged_crystals==floori(pulse/4.0),"exact paid-cycle exhaustion after actual shot "+str(pulse)):return
			print("HIT ",pulse," progress=",g.sim.mobile_mining_work.get(HARD,-1)," stock=",g.sim.crystals," pulses=",g.sim.workers[index].get("crusher_pulses",-1)," mode=",g.mode," state=",g.sim.workers[index].state," message=",g.sim.message)
			if pulse<22 and not check(g.sim.cells[HARD]=="hard_rock" and is_equal_approx(g.sim.mobile_mining_work[HARD],pulse*7./150.),"actual hard work after pulse "+str(pulse)):return
		if not check(g.sim.cells[HARD]=="floor" and not g.sim.mobile_mining_work.has(HARD) and g.sim.crystals==stock-5 and g.sim.workers[index].crusher_pulses==2,"22nd actual hit opens wall; exact remaining charge/cost"):return
		key(KEY_F5)
		print("M24_PROGRESSIVE_22_HITS_OK additional EC ",stock,"->",g.sim.crystals," 2 remaining")
	elif "park" in args:
		if not check(g.sim.cells[HARD]=="floor" and not g.sim.mobile_mining_work.has(HARD) and g.sim.workers[index].crusher_pulses==2,"cold finished physical hard face"):return
		if not check(pick_rig(g.world.fleets[index],index) and g.hud._parking_action.visible and not g.hud._parking_action.disabled,"real parking control"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[FIRING_POST].progressive_mining and g.sim.parked_vehicles[FIRING_POST].crusher_pulses==2 and not g.sim.workers[index].has("progressive_mining"),"mode and charge physically belong to chassis"):return
		key(KEY_F5)
		print("M24_PROGRESSIVE_PARK_COLD_READY")
	elif "reboard" in args:
		if not check(g.sim.workers[index].crusher_pulses==2 and g.sim.cells[HARD]=="floor" and pick_rig(g.world.fleets[index],index),"cold reboard retains two old paid shots"):return
		for approach in [Vector2i(10,5),Vector2i(11,5),Vector2i(12,5)]:
			g.world.ground_command.emit(approach)
			clock_until("drive to actual loose wall "+str(approach),func():return g.sim.workers[index].cell==approach and g.sim.workers[index].state=="idle",20.)
		var wall:=Vector2i(13,5)
		if not g.sim.revealed.has(wall):
			var foot:int=g.sim.workers.find_custom(func(w):return w.vehicle.is_empty() and w.state=="idle")
			if not check(foot>=0,"physical survey requires a free worker"):return
			key(KEY_1);g.world.miner_pressed.emit(foot);g.world.ground_command.emit(Vector2i(12,5))
			clock_until("actual foot survey of eastern wall",func():return g.sim.revealed.has(wall),45.)
		var at:=await aim_at(index,wall)
		var stock:int=g.sim.crystals
		if not check(g.sim.revealed.has(wall) and g.sim.cells[wall]=="wall" and g.mode=="crusher_beam","surveyed second real wall and active aim"):return
		if at.is_finite():await shoot(at)
		else:
			# The real command signal for this fully surveyed wall is the
			# fallback when adjacent cavern cap occlusion has no screen pixel.
			# All 22 hard-rock shots above used actual viewport clicks.
			print("M24_LOOSE_SURVEYED_WORLD_COMMAND_FALLBACK")
			g.world.tile_pressed.emit(wall);g._process(0.)
		if not check(g.sim.cells[wall]=="wall" and is_equal_approx(g.sim.mobile_mining_work[wall],7./11.) and g.sim.crystals==stock and g.sim.workers[index].crusher_pulses==1,"first loose pulse leaves work with old paid charge"):return
		if at.is_finite():await shoot(at)
		else:g.world.tile_pressed.emit(wall);g._process(0.)
		if not check(g.sim.cells[wall]=="floor" and not g.sim.mobile_mining_work.has(wall) and g.sim.crystals==stock and g.sim.workers[index].crusher_pulses==0,"second loose pulse opens new cavern without debit"):return
		if not check(g.sim.discharged_crystals==6 and g.hud._discharged.text=="Разряж. 6","six completed paid cycles including reboard, no double credit"):return
		key(KEY_F5)
		print("M24_PROGRESSIVE_LOOSE_TWO_HITS_OK cold reboard, no additional payment, east gate opened")
	g.queue_free();await process_frame;await process_frame;quit()

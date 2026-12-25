extends "res://tests/m21_empty_tunnel.gd"
# This test deliberately calls the game's offline foley planning entry.
# The ordinary headless audio gate is not bypassed for production playback.
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	var rider:bool="rider" in args
	var hover:bool="hover" in args
	var kind:="rapid_rider" if rider else "hover_scout" if hover else "tunnel_scout"
	var cue:="engine_water_loop" if rider else "engine_air_loop"
	if hover:
		if not check(g.current_id=="m12" and g.sim.parked_vehicles.size()==1,"actual cold independent Hover Scout order"):return
		if not g.sim.structures[Vector2i(2,7)].powered:
			cell(Vector2i(2,7),KEY_1);await process_frame
			input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
		g._engine_travelled.clear()
		clock_until("actual foot driver boards Hover Scout",func():return g.sim.workers.any(func(w):return w.vehicle=="hover_scout"),45.)
		if not check(g._engine_travelled.is_empty(),"paid independent mount/driver walking produces no motor motion event"):return
	var i:int=g.sim.workers.find_custom(func(w):return w.vehicle==kind)
	if not check(i>=0 and g.current_id==("m11" if rider else "m12" if hover else "m21"),"real cold vehicle slot "+kind):return
	if hover:
		var target:=Vector2i(-1,-1);var distance:=0
		for c in g.sim.revealed:
			if g.sim.cells[c] not in ["floor","rubble"] or g.sim.structures.has(c):continue
			var route=g.sim._route(g.sim.workers[i].cell,c,false)
			if route!=null and route.size()>distance:target=c;distance=route.size()
		if not check(distance>=5,"real dry route for Hover Scout"):return
		key(KEY_1);g.world.vehicle_pressed.emit(i);g.world.ground_command.emit(target)
		if not check(g.sim.workers[i].state=="direct_move","actual ground order for Hover Scout"):return
	elif not rider:
		var target:=Vector2i(9,6)
		if not check(g.sim.revealed.has(target) and issue_move(i,target),"actual previously surveyed flight route"):return
	# Ordinary local view focuses the actual moving worker. Keep the
	# planner's position weighting legitimate, not an injected voice.
	if not rider and not hover:
		if not check(select_tunnel(i),"actual selected aircraft"):return
	else:
		g.world.vehicle_pressed.emit(i)
	# In headless the production mixer gate intentionally stays off. Feed the
	# same planner used by the real frontend with actual fixed-step positions.
	var speed_button:Button=g.hud._flight_buttons.back()
	if not "normal" in args:
		for n in 3:input_click(speed_button.get_global_rect().get_center());await process_frame
	if not check(g.speed==(1.0 if "normal" in args else 2.0),"actual speed control"):return
	key(KEY_F3);g._process(0.)
	if not check(g.world.view_mode=="eye" and g.world.camera_worker==i,"actual selected local listener"):return
	g._sync_active_work_foley(0.0)
	if not check(not g._engine_loop_slots[cue].any(func(s):return s.worker==i and s.voice.playing),"cold selected craft does not manufacture motion before a fixed tick"):return
	var large:=0;var voiced:=0;var max_dist:=0.;var dt:=.25 if rider else .20
	for n in 20:
		var before:Vector2=g.sim.workers[i].pos
		g._process(dt)
		g._sync_active_work_foley(dt)
		var d:float=g.sim.workers[i].pos.distance_to(before)
		if d>=.55 and g.sim.workers[i].vehicle==kind:
			large+=1;max_dist=maxf(max_dist,d)
			var active:bool=g._engine_loop_slots[cue].any(func(s):return s.worker==i and s.level>.001 and s.voice.playing)
			voiced+=int(active)
			var sample_age:float=g._engine_motion[i]
			if not "baseline" in args and large==3:
				var pos:Vector2=g.sim.workers[i].pos
				key(KEY_ESCAPE);g._process(.20)
				if not check(g.pause_menu.visible and g.sim.workers[i].pos==pos and g._engine_travelled.is_empty(),"no route-motion event on actual paused simulation"):return
				# The normal audio-device guard calls this same cleanup.
				g._stop_work_audio()
				if not check(not g._engine_loop_slots[cue].any(func(s):return s.worker==i and s.voice.playing),"existing pause cleanup stops motor"):return
				key(KEY_ESCAPE)
			print("ENGINE_SAMPLE kind=",kind," travel=",d," age=",sample_age," voice=",active," state=",g.sim.workers[i].state)
		if g.sim.workers[i].state=="idle" and d<.001:break
	if not check(large>=3,"actual accelerated low-rate large movement samples "+str(large)):return
	if "baseline" in args:
		if not check(voiced==0,"old .55 cutoff reproduces silent motor planning "+str(voiced)+"/"+str(large)):return
		print("ENGINE_LARGE_SAMPLE_BASELINE ",kind," ",voiced,"/",large," max=",max_dist)
	else:
		if not check(voiced==large,"every physically valid large sample owns motor voice "+str(voiced)+"/"+str(large)):return
		# No active motion -> ordinary existing age/budget decay, not a
		# perpetual engine because the sample window was widened.
		for n in 100:
			if g.sim.workers[i].state=="idle":break
			g._process(.20);g._sync_active_work_foley(.20)
		for n in 6:g._process(.20);g._sync_active_work_foley(.20)
		if not check(not g._engine_loop_slots[cue].any(func(s):return s.worker==i and s.voice.playing),"stopped actual vehicle is silent in planner"):return
		print("ENGINE_LARGE_SAMPLE_REAL_OK ",kind," ",voiced,"/",large," max=",max_dist," stopped")
	quit()

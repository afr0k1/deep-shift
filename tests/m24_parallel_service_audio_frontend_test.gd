extends "res://tests/m24_dual_workshop_service_frontend_test.gd"
const CUE:="workshop_hoist_loop"
func slots()->Array:return g.get("_service_loop_slots")[CUE]
func pair()->Array:return g.sim.workers.filter(func(w):return w.state=="upgrading_vehicle")
func progress_state()->Array:return pair().map(func(w):return [w.target,w.cell,w.progress])
func power_toggle(c:Vector2i):
	act("dig",c);g._process(0.);await process_frame
	assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and pair().size()==2 and pair().all(func(w):return w.path.is_empty() and w.progress>0. and w.vehicle=="small_truck" and w.driver))
	assert(pair().any(func(w):return w.target==SHOP_A and w.cell==BAY_A) and pair().any(func(w):return w.target==SHOP_B and w.cell==BAY_B))
	assert(not slots().any(func(s):return s.voice.playing or s.level>.001))
	var stock:= [g.sim.ore,g.sim.crystals]
	var actual_before:=progress_state()
	g.world.focus_cell(Vector2i(4,8),8.0);g.world.render(g.sim,0.)
	if "read" in OS.get_cmdline_user_args():
		assert(not g.sim.structures[SHOP_A].powered and not g.sim.structures[SHOP_B].powered)
		for n in 12:g._process(1./30.);g._sync_service_loops(1./30.)
		assert(progress_state()==actual_before and not slots().any(func(s):return s.voice.playing))
		await power_toggle(SHOP_A);await power_toggle(SHOP_B)
		for n in 6:g._process(1./30.);g._sync_service_loops(1./30.)
		assert(slots().filter(func(s):return s.voice.playing and s.level>.001).size()==2)
		clock_until("both physical upgrades complete",func():return g.sim.workers.filter(func(w):return w.vehicle=="small_truck" and w.get("vehicle_upgraded",false)).size()==2,20.)
		for n in 12:g._process(1./30.);g._sync_service_loops(1./30.)
		assert(not slots().any(func(s):return s.voice.playing or s.level>.001) and stock==[g.sim.ore,g.sim.crystals])
		print("M24_SERVICE_COLD_REAL_OK dark paused both, resumed real upgrades, two existing voices, completion and no double debit")
		quit();return
	assert(g.sim.structures[SHOP_A].powered and g.sim.structures[SHOP_B].powered)
	for n in 6:g._process(1./30.);g._sync_service_loops(1./30.)
	assert(progress_state()!=actual_before)
	var active:Array=slots().filter(func(s):return s.voice.playing and s.level>.001)
	assert(active.size()==2)
	var gain:float=active.reduce(func(t,s):return t+float(s.level),0.)
	assert(absf(gain-.85)<.001 and absf(g._machine_levels[CUE]-gain)<.001)
	for slot in active:
		var w:Dictionary=g.sim.workers[slot.worker]
		var at:=Vector3(float(w.pos.x),.5,float(w.pos.y))
		var exact:Vector2=g.world.cam.unproject_position(at)
		assert(slot.site==w.target and slot.voice.position.distance_to(exact)<.01 and slot.voice.stream==g._sound_bank.get_stream(CUE))
	assert(active[0].voice.position.distance_to(active[1].voice.position)>120.)
	print("M24_SERVICE_SPATIAL_ACTUAL dual bays=",active.map(func(s):return [s.site,s.voice.position])," aggregate=",gain)
	var before_focus:=progress_state()
	assert(g.sim.revealed.has(Vector2i(23,5)));g.world.focus_cell(Vector2i(23,5),5.0);g.world.render(g.sim,0.)
	g._sync_service_loops(.25)
	assert(not slots().any(func(s):return s.voice.playing or s.level>.001) and progress_state()==before_focus)
	g.world.focus_cell(Vector2i(4,8),8.0);g.world.render(g.sim,0.);g._sync_service_loops(.25)
	assert(slots().filter(func(s):return s.voice.playing and s.level>.001).size()==2)
	var before_pause:=progress_state()
	key(KEY_ESCAPE);g._process(.25)
	assert(g.paused and progress_state()==before_pause and not slots().any(func(s):return s.voice.playing or s.level>.001))
	key(KEY_ESCAPE);g._process(0.);g._sync_service_loops(.2)
	assert(slots().filter(func(s):return s.voice.playing).size()==2)
	await power_toggle(SHOP_A);assert(not g.sim.structures[SHOP_A].powered and g.sim.structures[SHOP_B].powered)
	var p_a:float=pair().filter(func(w):return w.target==SHOP_A)[0].progress
	var p_b:float=pair().filter(func(w):return w.target==SHOP_B)[0].progress
	for n in 6:g._process(1./30.);g._sync_service_loops(1./30.)
	assert(is_equal_approx(pair().filter(func(w):return w.target==SHOP_A)[0].progress,p_a) and pair().filter(func(w):return w.target==SHOP_B)[0].progress>p_b)
	assert(not slots().any(func(s):return s.site==SHOP_A and s.voice.playing) and slots().any(func(s):return s.site==SHOP_B and s.voice.playing))
	await power_toggle(SHOP_B);assert(not g.sim.structures[SHOP_B].powered)
	for n in 8:g._process(1./30.);g._sync_service_loops(1./30.)
	assert(not slots().any(func(s):return s.voice.playing or s.level>.001) and pair().size()==2)
	key(KEY_F5);assert(Save.read_slot().state.workers.filter(func(w):return w.state=="upgrading_vehicle").size()==2 and stock==[g.sim.ore,g.sim.crystals])
	print("M24_SERVICE_POWER_PAUSE_SAVED one physically stops while other moves, both dark held for cold process")
	quit()

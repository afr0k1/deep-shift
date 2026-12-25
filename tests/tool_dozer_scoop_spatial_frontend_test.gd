extends "res://tests/m24_empty_dozer.gd"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m24")
	var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="loader_dozer")
	assert(index>=0 and g.sim.workers[index].state=="dozer_clearing" and g.sim.workers[index].progress>.1 and g.sim.cells[RUBBLE]=="rubble")
	g.world.focus_cell(RUBBLE,7.,.85);g.world.render(g.sim,0.)
	var point:=Vector3(RUBBLE.x,.42,RUBBLE.y)
	assert(g._world_audio_weight(point)>.001 and g.world.cam.is_position_in_frustum(point))
	var saw:=false;var engine:=false;var last_id:=-1
	for f in 1000:
		g._sync_active_work_foley(1./30.)
		var w:Dictionary=g.sim.workers[index]
		if w.state=="dozer_clearing" and w.path.is_empty() and w.progress>0. and g.sim.cells[RUBBLE]=="rubble":
			var slots:Array=g._tool_loop_slots["dozer_scoop_loop"]
			var j:int=slots.find_custom(func(s):return s.worker==index and s.target==RUBBLE and s.level>.001)
			if j>=0:
				if last_id>=0:assert(last_id==j)
				last_id=j
				var slot:Dictionary=slots[j]
				assert(slot.voice.stream==g._sound_bank.get_stream("dozer_scoop_loop") and slot.voice.position.distance_to(g.world.cam.unproject_position(point))<12.)
				assert(float(g._machine_levels["dozer_scoop_loop"])<=.86+.001 and g._tool_loop_slots["shovel_work_loop"].all(func(s):return s.worker!=index))
				saw=true
			if g._engine_loop_slots["engine_heavy_loop"].any(func(s):return s.worker==index and s.level>.001):engine=true
		if g.sim.cells[RUBBLE]=="floor" and w.state=="idle":break
		g._process(1./30.)
	for i in 12:g._sync_active_work_foley(.05)
	assert(saw and engine and g.sim.cells[RUBBLE]=="floor" and g._tool_loop_slots["dozer_scoop_loop"].all(func(s):return s.level==0. and s.worker<0))
	print("DOZER_SCOOP_REAL_SPATIAL_OK actual saved moving rig and distinct motor, correct existing scoop recording, rubble cleared and work slot stopped")
	quit()

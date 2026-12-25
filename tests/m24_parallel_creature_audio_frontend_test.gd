extends "res://tests/m24_empty_large_cutter.gd"

func moving_records()->Dictionary:
	var rec:Dictionary={}
	for i in g.sim.monsters.size():
		var m:Dictionary=g.sim.monsters[i]
		if m.kind!="bat" or m.state not in ["roaming","retreating"] or m.next==Sim.NONE or m.get("defense_frozen",0.)>0.:continue
		var p:Vector2=m.pos
		if p.distance_squared_to(Vector2(m.cell))<.000001:continue
		var tile:=Vector2i(p.round());var point:=Vector3(p.x,.6,p.y)
		if not g.sim.revealed.has(tile) or not g.world.cam.is_position_in_frustum(point):continue
		var w:float=g._world_audio_weight(point)
		if w>.001:rec[i]={"position":g.world.cam.unproject_position(point),"weight":w}
	return rec
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	if "cold" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and g.sim.revealed.has(Vector2i(16,10)))
		var slots:Array=g.get("_creature_loop_slots")["bat_flight_loop"]
		assert(not slots.any(func(s):return s.voice.playing or s.level>.001))
		for n in 180:
			g._process(1./30.);g._sync_creature_loops(1./30.)
			if slots.filter(func(s):return s.voice.playing and s.level>.001).size()>=2:break
		assert(slots.filter(func(s):return s.voice.playing and s.level>.001).size()>=2)
		assert(slots.filter(func(s):return s.voice.playing).all(func(s):return s.voice.stream==g._sound_bank.get_stream("bat_flight_loop")))
		print("M24_CREATURE_SPATIAL_COLD_OK no stale voice; two actual moving flocks restart existing recorded asset")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(23);g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and g.sim.monsters.filter(func(m):return m.kind=="bat").size()==2)
	assert(not g.sim.revealed.has(Vector2i(16,10)))
	act("dig",Vector2i(13,5))
	clock_until("ordinary loose divider opens second bat gallery",func():return g.sim.cells[Vector2i(13,5)]!="wall" and g.sim.revealed.has(Vector2i(16,10)),40.)
	assert(g.sim.revealed.has(Vector2i(10,10)) and not g.sim.finished and not g.sim.failed)
	# Camera-only focus puts both physically moving bats in the field of view.
	g.world.focus_cell(Vector2i(13,10),14.0);g.world.render(g.sim,0.)
	var best:=0.;var samples:=0;var cue:="bat_flight_loop"
	for frame_i in 360:
		g._process(1./30.)
		g._sync_creature_loops(1./30.)
		var rec:=moving_records()
		if rec.size()!=2:continue
		var vals:Array=rec.values();var dist:float=vals[0].position.distance_to(vals[1].position)
		if dist<80.:continue
		samples+=1
		var weight:float=float(vals[0].weight)+float(vals[1].weight)
		var gain:=minf(.68,.57*sqrt(weight))
		if "baseline" in OS.get_cmdline_user_args():
			var player:AudioStreamPlayer2D=g._extra_machine_players[cue]
			var center:Vector2=(vals[0].position*float(vals[0].weight)+vals[1].position*float(vals[1].weight))/weight
			if player.position.distance_to(center)<30. and dist>best:
				best=dist
				print("OLD_BAT_CENTROID actual pair ",rec," one position ",player.position," old desired budget=",gain)
		else:
			var slots:Array=g.get("_creature_loop_slots")[cue]
			var active:Array=slots.filter(func(s):return rec.has(s.actor) and s.level>.001 and s.voice.playing)
			if active.size()!=2:continue
			var separation:float=active[0].voice.position.distance_to(active[1].voice.position)
			var total:float=slots.reduce(func(level,s):return level+float(s.level),0.)
			assert(total<=.681 and absf(total-float(g._machine_levels[cue]))<.001)
			if absf(total-gain)<.02 and separation>70. and separation>best:
				best=separation
				print("NEW_BAT_SPATIAL_PAIR actual pair ",rec," positions ",active.map(func(s):return s.voice.position)," sum=",total," old desired budget=",gain)
		if samples>=20 and best>80.:break
	assert(samples>=20 and best>80.)
	if "baseline" not in OS.get_cmdline_user_args():
		key(KEY_ESCAPE);g._process(.20)
		assert(g.paused and not g.get("_creature_loop_slots")[cue].any(func(s):return s.voice.playing or s.level>.001))
		key(KEY_ESCAPE);g._process(.2);g._sync_creature_loops(.2)
		# Camera-only view change cannot create a voice beyond the active
		# viewport, even while the flocks continue their actual patrols.
		g.world.focus_cell(Vector2i(1,2),5.0);g.world.render(g.sim,0.)
		for n in 12:g._process(1./30.);g._sync_creature_loops(1./30.)
		assert(moving_records().is_empty() and not g.get("_creature_loop_slots")[cue].any(func(s):return s.voice.playing or s.level>.001))
		g.world.focus_cell(Vector2i(13,10),14.0);g.world.render(g.sim,0.)
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		g.hud.menu_requested.emit();g.menu.continue_requested.emit();g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and not g.get("_creature_loop_slots")[cue].any(func(s):return s.voice.playing or s.level>.001))
		for n in 120:
			g._process(1./30.);g._sync_creature_loops(1./30.)
			if g.get("_creature_loop_slots")[cue].filter(func(s):return s.voice.playing and s.level>.001).size()>=2:break
		assert(g.get("_creature_loop_slots")[cue].filter(func(s):return s.voice.playing and s.level>.001).size()>=2)
		g._stop_work_audio()
		assert(not g.get("_creature_loop_slots")[cue].any(func(s):return s.voice.playing or s.level>.001))
	print("M24_CREATURE_SPATIAL_PROBE_OK samples=",samples," max_separation=",best," mode=",OS.get_cmdline_user_args())
	quit()

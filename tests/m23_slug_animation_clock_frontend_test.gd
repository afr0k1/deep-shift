extends "res://tests/m24_empty_large_cutter.gd"
const PLANT23:=Vector2i(2,8)
const FENCE23:=Vector2i(2,9)
const SNAP:="user://slug_clock_visual_fixture.bin"
func slug_index()->int:
	return g.sim.monsters.find_custom(func(m):return m.kind=="slug" and m.state=="retreating" and Vector2i(roundi(m.pos.x),roundi(m.pos.y))==PLANT23)
func signature(i:int)->Array:
	var model:Node3D=g.world._monster_models[i]
	var mantle:Node3D=model.get_node("Slime")
	var head:Node3D=mantle.get_node("Face")
	var snout:Node3D=head.get_node("Siphon")
	var material:ShaderMaterial=mantle.get_node("Mantle").material_override
	var mark:Node3D=g.world._drain_marks[PLANT23]
	var mote:Node3D=mark.get_node("Mote1")
	return [g.sim.elapsed_active_seconds(),g.sim.slug_drains[PLANT23],g.sim.monsters[i].duplicate(true),mantle.transform,head.transform,snout.transform,snout.get_node("Spark").visible,material.get_shader_parameter("sim_time"),material.get_shader_parameter("draining"),mark.transform,mote.transform]
func same(a:Array,b:Array)->bool:
	if a.size()!=b.size():return false
	for i in a.size():
		if a[i] is Transform3D:
			if not a[i].is_equal_approx(b[i]):return false
		elif a[i] is float:
			if not is_equal_approx(a[i],b[i]):return false
		elif a[i]!=b[i]:return false
	return true

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(22);g.set_process(false)
		if not check(g.current_id=="m23" and g.sim.crystals==3 and g.sim.ore==8,"authored standard M23 stock"):return
		act("power_station",PLANT23);act("energy_fence",FENCE23)
		if not check(g.sim.structures.get(PLANT23,{}).get("powered",false),"actual powered plant"):return
		for p in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2),Vector2i(6,2)]:
			act("dig",p)
			clock_until("ordinary seam "+str(p),func():return g.sim.cells[p] in ["floor","rubble"],45.)
			for j in 120:g._process(1./30.)
		clock_until("natural slug reaches powered plant",func():return g.sim.slug_drains.has(PLANT23) and slug_index()>=0,160.)
		var i:=slug_index()
		if not check(i>=0 and g.sim.crystals==11 and not g.sim.structures[PLANT23].powered and g.world._drain_marks.has(PLANT23),"natural real slug drain and unchanged 11 stocked "+str(g.sim.crystals)):return
		var before:=signature(i)
		if not check(is_equal_approx(before[7],g.sim.elapsed_active_seconds()) and before[8]>.5,"actual charged shader uniform tracks simulation clock"):return
		key(KEY_ESCAPE);await process_frame
		if not check(g.pause_menu.visible and g.paused and g.world.animation_paused,"actual Pause visible"):return
		g.world.render(g.sim,0.);await process_frame
		var paused:=signature(i)
		await create_timer(.30).timeout
		for rep in 8:g.world.render(g.sim,0.);await process_frame
		if not check(same(paused,signature(i)),"paused slug pose, spark, shader clock and outage mote invariant despite wall time"):return
		input_click(g.pause_menu._save.get_global_rect().get_center());await process_frame
		var slot:=Save.read_slot()
		if not check(slot.state.slug_drains.has(PLANT23) and slot.state.crystals==11,"actual paused saved slot"):return
		var store:=FileAccess.open(SNAP,FileAccess.WRITE);store.store_var(paused);store.close()
		print("M23_SLUG_VISUAL_CLOCK_COLD_READY t=",paused[0]," remaining=",paused[1]," stock=",g.sim.crystals," uniform=",paused[7])
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var i:=slug_index()
		if not check(g.current_id=="m23" and i>=0 and g.sim.slug_drains.has(PLANT23),"actual cold slug contact"):return
		var file:=FileAccess.open(SNAP,FileAccess.READ);var before:Array=file.get_var();file.close()
		g.world.render(g.sim,0.);await process_frame
		if not check(same(before,signature(i)),"cold Continue reproduces exact pose, shader time, remaining and ring"):return
		var first:int=g.sim.elapsed_ticks;var remaining:float=g.sim.slug_drains[PLANT23]
		for k in 6:g._process(1./30.)
		if not check(g.sim.elapsed_ticks>first and g.sim.slug_drains.has(PLANT23) and not same(before,signature(i)),"simulation time actually advances active drain visuals"):return
		# Compare the crawling mesh also at exactly one authoritative tick
		# after the slug has left the drained cell; redraws cannot idle it.
		clock_until("slug physically retreats away from building",func():return g.sim.monsters[i].state=="retreating" and Vector2i(roundi(g.sim.monsters[i].pos.x),roundi(g.sim.monsters[i].pos.y))!=PLANT23 and g.sim.monsters[i].next!=Sim.NONE,3.)
		var model:Node3D=g.world._monster_models[i];var slime:Node3D=model.get_node("Slime")
		g.world.render(g.sim,0.);var pose:Transform3D=slime.transform
		for k in 5:g.world.render(g.sim,0.);await process_frame
		if not check(pose.is_equal_approx(slime.transform),"same-tick crawling pose not reset by repeated render"):return
		clock_until("visual motes settle near actual outage end",func():return g.sim.slug_drains.has(PLANT23) and g.sim.slug_drains[PLANT23]<.25,8.)
		var mote:Node3D=g.world._drain_marks[PLANT23].get_node("Mote1")
		if not check(mote.scale.y<.06 and mote.scale.y>0. and not g.sim.structures[PLANT23].powered,"motes visibly shrinking before real restoration"):return
		clock_until("original outage expires and power returns",func():return not g.sim.slug_drains.has(PLANT23) and g.sim.structures[PLANT23].powered,8.)
		if not check(absf(float(g.sim.elapsed_ticks-first)*Sim.STEP-remaining)<.08 and g.sim.crystals==11 and not g.world._drain_marks.has(PLANT23),"exact existing power timing and no stock change"):return
		print("M23_SLUG_VISUAL_CLOCK_REAL_OK pause/cold pose/shader/ring, moving redraw, original outage=",remaining," stock=11")
	g.queue_free();await process_frame;await process_frame;quit()

extends "res://tests/m03_parallel_tool_fetch_frontend_test.gd"
const Stroke=preload("res://game/visual/shovel_stroke.gd")
func active_tools(tool:String,targets:Array)->Array:
	var result:Array=[]
	for n in g.sim.workers.size():
		var w:Dictionary=g.sim.workers[n]
		if w.state!=("reinforcing" if tool=="hammer" else "digging") or w.target not in targets or not w.path.is_empty() or float(w.progress)<=0.:continue
		var p:=Vector3(w.target.x,.42,w.target.y)
		if not g.world.cam.is_position_in_frustum(p):continue
		var weight:float=g._world_audio_weight(p)
		if tool=="shovel":weight*=Stroke.contact(float(w.progress))**2
		if weight>.001:result.append({"worker":n,"target":w.target,"position":g.world.cam.unproject_position(p),"weight":weight})
	return result
func work_cell(target:Vector2i,index:int,hammer:bool)->Vector2i:
	if not hammer:return target
	var options:Array=[]
	for dir in g.sim.DIRECTIONS:
		var c:Vector2i=target+dir
		if g.sim.cells.get(c) not in ["floor","rubble","base"] or (g.sim.fog_enabled and not g.sim.revealed.has(c)):continue
		var route=g.sim._route(g.sim.workers[index].cell,c,false,false,false,g.sim.fog_enabled)
		if route!=null:options.append([route.size(),c])
	assert(not options.is_empty(),"no real approach to wall")
	options.sort_custom(func(a,b):return a[0]<b[0]);return options[0][1]
func go():
	await setup()
	var hammer:bool="hammer" in OS.get_cmdline_user_args()
	var tool:="hammer" if hammer else "shovel"
	var cue:="wall_hammer_loop" if hammer else "shovel_work_loop"
	var targets:Array=[WALL1,WALL2] if hammer else [A,B]
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and fetchers(tool).size()==2)
	key(KEY_F6);await process_frame
	if hammer:
		input_click(g.hud._service_jobs_button.get_global_rect().get_center());await process_frame
		assert(g.sim.service_jobs_enabled())
	var category:="brace" if hammer else "clear"
	var switch:Button=g.hud._job_rows[category][0]
	input_click(switch.get_global_rect().get_center());await process_frame
	assert(not g.sim.job_enabled(category))
	clock_until("both real tools physically collected while work paused",func():return g.sim.workers.filter(func(w):return w.tools.has(tool)).size()==2 and fetchers(tool).is_empty(),60.)
	var crew:Array=[]
	for n in g.sim.workers.size():
		if g.sim.workers[n].tools.has(tool):crew.append(n)
	assert(crew.size()==2)
	var positions:Array=[]
	for i in crew.size():
		var dest:=work_cell(targets[i],crew[i],hammer);positions.append(dest)
		g.hud.select_mode("dig");g.world.miner_pressed.emit(crew[i]);g.world.ground_command.emit(dest)
	clock_until("real workers walk to different work cells",func():return g.sim.workers[crew[0]].cell==positions[0] and g.sim.workers[crew[1]].cell==positions[1] and g.sim.workers[crew[0]].state=="idle" and g.sim.workers[crew[1]].state=="idle",70.)
	# A wide shared view; worksites remain exactly their actual positions.
	var focus:=Vector2i((targets[0]+targets[1])/2)
	g.world.focus_cell(focus,9.,.25);g.world.render(g.sim,0.)
	for c in targets:assert(g._world_audio_weight(Vector3(c.x,.42,c.y))>.001 and g.world.cam.is_position_in_frustum(Vector3(c.x,.42,c.y)))
	input_click(switch.get_global_rect().get_center());await process_frame
	assert(g.sim.job_enabled(category))
	var dual:=0;var max_level:=0.
	for i in 2000:
		g._process(1./30.);g._sync_active_work_foley(1./30.)
		var actual:=active_tools(tool,targets)
		if actual.size()==2:
			var slots:Array=g._tool_loop_slots[cue]
			var active:Array=[]
			for rec in actual:
				var index:int=slots.find_custom(func(slot):return slot.worker==rec.worker and slot.target==rec.target and slot.level>.001)
				if index>=0:active.append(slots[index])
			if active.size()==2:
				assert(active[0].voice.position.distance_to(active[1].voice.position)>25. and active[0].voice.stream==g._sound_bank.get_stream(cue) and active[1].voice.stream==g._sound_bank.get_stream(cue))
				var sum:float=slots.reduce(func(total,slot):return total+float(slot.level),0.0)
				assert(sum<=.86+.001 and is_equal_approx(sum,float(g._machine_levels[cue])))
				if dual==0:print("M03_TOOL_SPATIAL_REAL ",tool," positions=",active.map(func(s):return s.voice.position)," aggregate=",sum)
				dual+=1;max_level=maxf(max_level,sum)
		if targets.all(func(c):return g.sim.reinforced_walls.has(c) if hammer else g.sim.cells[c]=="floor"):break
	for i in 12:g._sync_active_work_foley(.05)
	assert(dual>0 and targets.all(func(c):return g.sim.reinforced_walls.has(c) if hammer else g.sim.cells[c]=="floor") and g._tool_loop_slots[cue].all(func(slot):return slot.level==0. and slot.worker<0))
	print("M03_TOOL_SPATIAL_OK ",tool," simultaneously audible plan frames=",dual," max aggregate=",max_level," both normal jobs complete; no PCM claim")
	quit()

extends "res://tests/late_two_face_drill_frontend_test.gd"
var selected:int=-1
func cold():
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
func active_indices()->Array:
	return range(g.sim.workers.size()).filter(func(i):return g.sim.workers[i].target==face and g.sim.workers[i].state=="digging" and g.sim.workers[i].path.is_empty())
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	face=Vector2i(13,8)
	if "read" in args:
		await cold();assert(g.current_id=="m16" and active_indices().size()==2 and g.sim.assisted_drill_work.has(face))
		var ratio:float=g.sim.assisted_drill_work[face];var tick:int=g.sim.elapsed_ticks
		var resting:=active_indices().filter(func(i):return g.sim.call("exhaustion_breather_phase",g.sim.workers[i],i)>=.3)
		assert(resting.size()==1)
		var id:int=resting[0];var suit:Node3D=g.world.miners[id].get_node("Suit")
		var phase:float=g.sim.call("exhaustion_breather_phase",g.sim.workers[id],id)
		assert(absf(suit.get_meta("exhaustion_breather",-1.)-phase)<.00001)
		key(KEY_ESCAPE);g._process(.5);g._process(.5);assert(g.paused and g.sim.elapsed_ticks==tick and g.sim.assisted_drill_work[face]==ratio and suit.get_meta("exhaustion_breather")==phase)
		key(KEY_ESCAPE);focus_tile(face);g.sim.excavation_sound.connect(func(c,p):if p==face:effects.append(c))
		clock_until("same shared cut continues after finite breather",func():return g.sim.cells[face] in ["floor","rubble"],15.)
		assert(effects==["dig"] and not g.sim.assisted_drill_work.has(face) and not g.sim.queued.has(face))
		# An exhausted physically hauling worker still transports cargo normally.
		var seam:=Vector2i(8,9)
		focus_tile(seam);cell(seam,KEY_1)
		clock_until("crystal cut",func():return g.sim.piles.has(seam),25.)
		var stock:int=g.sim.crystals;g.hud.priority_requested.emit("toggle_auto_collect")
		var carrying:=false
		for k in 900:
			g._process(1./30.)
			for i in g.sim.workers.size():
				var w:Dictionary=g.sim.workers[i]
				if not w.cargo.is_empty() or not w.cargo_units.is_empty():
					assert(g.sim.call("exhaustion_breather_phase",w,i)<0.);carrying=true
			if g.sim.crystals>stock:break
		assert(carrying and g.sim.crystals>stock)
		print("M16_BREATHER_COLD_OK tick=",tick," phase=",phase," frozen pause, one cut ",effects," and actual exhausted cargo delivery ",stock,"->",g.sim.crystals)
		g.hud.priority_requested.emit("toggle_auto_collect")
		var plant:=Vector2i(2,8);var support:=Vector2i(2,7)
		focus_tile(plant);cell(plant,KEY_3);cell(plant,KEY_1)
		assert(g.hud._energy_action.visible and not g.hud._energy_action.disabled)
		input_click(g.hud._energy_action.get_global_rect().get_center())
		clock_until("actual fuel to hungry crew",func():return g.sim.structures[plant].powered,25.)
		focus_tile(support);cell(support,KEY_5)
		assert(g.sim.structures[support].powered)
		clock_until("actual meal finishes after complete exhaustion",func():return g.sim.workers.any(func(w):return w.nutrition>=.995),12.)
		var fed:int=g.sim.workers.find_custom(func(w):return w.nutrition>=.995)
		assert(fed>=0 and g.sim.call("exhaustion_breather_phase",g.sim.workers[fed],fed)<0. and (g.sim.workers[fed].cell-support).length_squared()==1)
		print("M16_BREATHER_FOOD_OK physical meal restores 100% and removes exhaustion at actual canteen for worker ",fed)
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(15);g.set_process(false);g._process(0.)
	assert(g.current_id=="m16" and g.sim.food_enabled and g.sim.oxygen_remaining<0. and g.sim.cells[face]=="wall")
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	var a:int=g.sim.workers.find_custom(func(w):return w.cell.x<13)
	var b:int=g.sim.workers.find_custom(func(w):return w.cell.x>13)
	assert(a>=0 and b>=0)
	move_miner(a,face+Vector2i.LEFT);move_miner(b,face+Vector2i.RIGHT)
	for n in 400:
		if g.sim.workers[a].nutrition==0. and g.sim.workers[b].nutrition==0.:break
		g._process(2.)
	assert(g.sim.workers[a].nutrition==0. and g.sim.workers[b].nutrition==0. and not g.sim.failed and not g.sim.finished)
	print("M16_NATURAL_HUNGER tick=",g.sim.elapsed_ticks," nutrition=",[g.sim.workers[a].nutrition,g.sim.workers[b].nutrition])
	focus_tile(face);cell(face,KEY_1)
	clock_until("first actual hungry driller",func():return active_indices().size()==1,8.)
	assert(g.sim.can_assign_drill_helper(face))
	shift_wall();g._process(0.)
	clock_until("second actual hungry driller",func():return active_indices().size()==2,8.)
	assert(active_indices().has(a) and active_indices().has(b))
	var observed:int=0;var rested:int=0;var saved:bool=false
	for n in 180:
		var before:float=g.sim.assisted_drill_work.get(face,-1.)
		var pp:=[float(g.sim.workers[a].progress),float(g.sim.workers[b].progress)];var t:int=g.sim.elapsed_ticks
		g._process(1./30.)
		if g.sim.elapsed_ticks==t:continue
		if not g.sim.assisted_drill_work.has(face):break
		assert(g.sim.elapsed_ticks==t+1)
		var increment:float=0.
		for j in 2:
			var i:int=[a,b][j];var w:Dictionary=g.sim.workers[i]
			var phase:float=-1. if "baseline" in args else g.sim.call("exhaustion_breather_phase",w,i)
			var expected:float=0. if phase>=0. else Sim.STEP/g.sim._dig_duration(w)
			assert(absf(w.progress-pp[j]-expected)<.00001)
			increment+=expected
			if phase>=0.:rested+=1
		assert(absf(g.sim.assisted_drill_work[face]-before-increment)<.00001);observed+=1
		if "baseline" in args:
			if observed>=40:break
			continue
		for i in [a,b]:
			var phase:float=g.sim.call("exhaustion_breather_phase",g.sim.workers[i],i)
			if phase<.35 or phase>.65 or g.sim.assisted_drill_work[face]>.8:continue
			var other:int=b if i==a else a
			assert(g.sim.call("exhaustion_breather_phase",g.sim.workers[other],other)<0.)
			var suit:Node3D=g.world.miners[i].get_node("Suit")
			assert(absf(suit.get_meta("exhaustion_breather",-1.)-phase)<.00001 and suit.rotation.x>.12)
			assert(g.world.call("_crew_action_key",g.sim,g.sim.workers[i],i)=="support_station")
			g._sync_active_work_foley(.25)
			assert(g._drill_contacts.has(i) and not g._drill_contacts[i].audible and g._drill_contacts.has(other) and g._drill_contacts[other].audible)
			g.world.miner_pressed.emit(i);g._process(0.)
			assert(g._selected_miner==i and g._miner_task_hint(g.sim.workers[i])=="Переводит дух")
			key(KEY_F5);assert(Save.read_slot().state.elapsed_ticks==g.sim.elapsed_ticks)
			print("M16_BREATHER_WRITE_OK actual hungry workers at ",g.sim.workers[a].cell," and ",g.sim.workers[b].cell," observed=",observed," rest ticks=",rested," live phase=",phase," ratio=",g.sim.assisted_drill_work[face]," pose/hud/real loop silence")
			saved=true;break
		if saved:break
	if "baseline" in args:
		assert(observed>=40 and rested==0);print("M16_BREATHER_BASELINE_CONTINUOUS exhausted workers both contributed on all ",observed," ticks")
	else:assert(saved and rested>0)
	quit()

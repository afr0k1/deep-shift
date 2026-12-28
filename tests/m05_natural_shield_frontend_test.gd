extends "res://tests/m05_standard_camera_hold_up.gd"
const Save=preload("res://game/mission_save.gd")
const UNDER:=Vector2i(6,7)
const EDGE:=Vector2i(5,7)
const SAFE:=Vector2i(3,7)
var falls:Array=[]
var warnings:Array=[]
var exits:Array=[]
func insist(ok:bool,message:String)->bool:
	if not ok:push_error(message);quit(1)
	return ok
func time_to(tick:int):
	var s=g.sim
	for i in range(1600):
		if s.elapsed_ticks>=tick:break
		g._process(1./30.);frame+=1
	assert(s.elapsed_ticks==tick,str([s.elapsed_ticks,tick]))
func right_to(i:int,c:Vector2i):
	key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i) and g._selected_miner==i)
	var at:=Vector2.INF
	for yaw in [-.7,.7,1.4,-1.4,2.3,-2.3,PI,0.]:
		g.world.focus_cell(c,8.,yaw);g.world.render(g.sim,0.)
		at=screen_cell(c)
		if at.is_finite():break
	assert(at.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	g._process(0.)
	assert(g.sim.workers[i].target==c and g.sim.workers[i].state=="direct_move",str([g.sim.message,g.sim.workers[i]]))
func shield_at(v:int):
	assert(g.sim.worker_shield(0)==v,str([v,g.sim.worker_shield(0),g.sim.elapsed_ticks,g.sim.workers[0].cell]))
	assert(g.sim.workers.slice(1).all(func(w):return int(w.get("shield",100))==100))
func await_idle_at(c:Vector2i):
	clock_until("worker physically reaches "+str(c),func():return g.sim.workers[0].cell==c and g.sim.workers[0].state=="idle",15.)
func answer05(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func play_out():
	var s=g.sim
	for c in [Vector2i(4,8),Vector2i(8,7),Vector2i(12,5),Vector2i(15,12),Vector2i(11,3),Vector2i(12,8),Vector2i(13,12)]:
		mine(c)
	clock_until("four real crystal deliveries",func():return s.delivered_crystals==4,95.)
	assert(not s.finished and not s.failed)
	mine(Vector2i(20,12))
	clock_until("fifth actually reaches depot",func():return s.finished and s.delivered_crystals==5,200.)
	assert(s.finished and not s.failed and g.hud._victory.visible)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	var fresh:bool="initial" in a or "escape" in a or "brace" in a
	if fresh:await launch_row(4,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m05" and s.resource_priority.get("natural_shield_falls",false) and s.goal==5 and s.shield_enabled)
	s.visible_landslide_impact.connect(func(p):falls.append([s.elapsed_ticks,p,s.worker_shield(0)]))
	s.rockfall_warning_started.connect(func(p):warnings.append([s.elapsed_ticks,p,s.worker_shield(0)]))
	s.shield_exit_for_service.connect(func(i,voluntary):exits.append([i,voluntary,s.elapsed_ticks]))
	var count:int=s.workers.size()
	if "brace" in a:
		g.world.focus_cell(Slope,8.,-.7);g.world.render(s,0.);cell(Slope,KEY_H)
		clock_until("actual early H brace",func():return s.reinforced_walls.has(Slope),12.)
		assert(s.elapsed_ticks<210)
		time_to(900);shield_at(100)
		assert(s.rubble_depth.get(Landing,0)==0 and s.rubble_depth.get(Ceiling,0)==0 and falls.is_empty() and s.active_worker_count()==count)
		print("M05_NATURAL_SHIELD_BRACE_CONTROL_OK tick900 shield100 no real falls or ceiling rubble");quit();return
	if fresh:
		shield_at(100);right_to(0,UNDER);await_idle_at(UNDER)
		assert(s.elapsed_ticks<210)
		time_to(209);shield_at(100);time_to(210);shield_at(75)
		assert(s.ceiling_hazards[UNDER].done and s.rubble_depth.get(UNDER,0)==2)
		clock_until("first real hit stuns then ends",func():return s.workers[0].stun<=0.,4.)
		if "escape" in a:
			right_to(0,SAFE);await_idle_at(SAFE);assert(s.elapsed_ticks<360)
			time_to(900);shield_at(75);assert(s.active_worker_count()==count and s.rubble_depth.get(Landing,0)==3)
			print("M05_NATURAL_SHIELD_ESCAPE_CONTROL_OK tick900 shield75 actual three later falls avoided");quit();return
		right_to(0,EDGE);await_idle_at(EDGE);assert(s.elapsed_ticks<360)
		time_to(359);shield_at(75);time_to(360);shield_at(50)
		time_to(629);shield_at(50);time_to(630);shield_at(25)
		assert(s.rubble_depth.get(Landing,0)==2 and s.active_worker_count()==count and s.workers[0].cell==EDGE)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.elapsed_ticks==630 and slot.state.workers[0].shield==25 and slot.state.workers[0].cell==EDGE and slot.state.collapse_sources[Slope].bursts==1)
		print("M05_NATURAL_SHIELD_25_F5_OK hits at210/360/630, falls/warnings=",falls," / ",warnings," crew=",count);quit();return
	assert(s.elapsed_ticks==630 and s.workers[0].cell==EDGE and s.active_worker_count()==count);shield_at(25)
	if "voluntary" in a:
		# Voluntary evacuation through the ordinary visible button. Cancel
		# and confirm both occur at the same saved tick, no stock change.
		g.world.focus_cell(EDGE,8.,-.7);g.world.render(s,0.);key(KEY_1);assert(click_worker_pixel(0) and g._selected_miner==0)
		var b:Button=g.hud._miner_evacuation;assert(b.is_visible_in_tree() and not b.disabled)
		var before:Array=[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.active_worker_count()]
		input_click(b.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible)
		await answer05(g._evacuation_dialog.get_cancel_button());shield_at(25);assert(before==[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.active_worker_count()])
		input_click(b.get_global_rect().get_center());await process_frame;await answer05(g._evacuation_dialog.get_ok_button())
		assert(s.workers[0].state=="evacuated" and s.active_worker_count()==count-1 and exits==[[0,true,630]] and s.elapsed_ticks==630 and s.ore==before[1] and s.crystals==before[2])
		time_to(900);assert(s.rubble_depth.get(Landing,0)==3 and s.active_worker_count()==count-1)
		print("M05_NATURAL_SHIELD_VOLUNTARY_OK t630 cancel then actual confirm, crew=",s.active_worker_count()," final scheduled fall t900")
	else:
		assert("forced" in a)
		time_to(899);shield_at(25);time_to(900)
		assert(s.worker_shield(0)==0 and s.workers[0].state=="evacuated" and s.active_worker_count()==count-1 and s.workers.size()==count and s.rubble_depth.get(Landing,0)==3 and exits==[[0,false,900]])
		print("M05_NATURAL_SHIELD_FORCED_OK t900 25→0, evacuated only target, crew=",s.active_worker_count())
	assert(not s.finished and not s.failed and not g.world.miners[0].visible)
	key(KEY_F5);var slot2:=Save.read_slot();assert(slot2.state.workers[0].state=="evacuated" and slot2.state.workers[0].shield==0 and slot2.state.elapsed_ticks==900)
	await play_out()
	assert(s.active_worker_count()==count-1 and s.workers[0].state=="evacuated")
	print("M05_NATURAL_SHIELD_SURVIVORS_WIN_OK branch=",a," stock=",s.delivered_crystals," survivors=",s.active_worker_count()," t=",s.elapsed_ticks);quit()

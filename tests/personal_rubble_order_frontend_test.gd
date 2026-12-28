extends "res://tests/selected_driller_hold_frontend_test.gd"
# Real candidate #58: M05/M09 ordinary physical cave falls; player-selected
# worker is reserved, walks for his shovel, and performs each real layer.
var target:Vector2i
var rises:Array=[]
var releases:Array=[]
var highest:=0

func observe_step(_phase:String,_frames:int):
	var d:int=g.sim.rubble_depth.get(target,0)
	if d>highest:
		highest=d;rises.append(g.sim.elapsed_ticks)

func listen():
	g.sim.excavation_sound.connect(func(cue,p):
		if cue=="shovel_release" and p==target:releases.append(g.sim.elapsed_ticks))

func visible_rubble_pixel(p:Vector2i)->Vector2:
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4,-.35,.35]:
		g.world.focus_cell(p,8.,angle);g.world.render(g.sim,0.)
		for z in [-.43,-.28,0.,.28,.43]:
			for x in [-.43,-.28,0.,.28,.43]:
				for y in [.04,.18,.42,.8,1.3,1.7]:
					var v:Vector2=g.world.cam.unproject_position(Vector3(p.x+x,y,p.y+z))
					if not Rect2(330,120,570,360).has_point(v):continue
					if g.world._pick(v)==p and g.world._pick_miner(v,g.world._pick_distance_sq)<0:return v
	return Vector2.INF

func ctrl_rubble(p:Vector2i):
	var at:=visible_rubble_pixel(p);assert(at.is_finite(),"Actual visible rubble pixel "+str(p))
	var seen:=[false]
	var watch:=func(c):seen[0]=c==p
	g.world.rubble_command.connect(watch)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.ctrl_pressed=true;e.pressed=down;root.push_input(e,true)
	g.world.rubble_command.disconnect(watch)
	assert(seen[0],"Actual Ctrl+RMB reached dedicated rubble input signal")
	g._process(0.);await process_frame

func ordinary_click(p:Vector2i):
	key(KEY_1)
	var at:=visible_rubble_pixel(p);assert(at.is_finite(),"Actual visible map click "+str(p))
	input_click(at);g._process(0.);await process_frame

func closest_at_store()->int:
	var s=g.sim;var nearest:=-1;var cost:=2147483647
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		if w.state!="idle" or w.vehicle!="":continue
		var path=s._tool_store_approach(w)
		if path==null:continue
		var ticks:int=s._foot_route_ticks(path,false)
		if ticks<cost:cost=ticks;nearest=i
	return nearest

func route_ticks(i:int,goal:Vector2i)->int:
	var s=g.sim;var w:Dictionary=s.workers[i];var r=s._route(w.cell,goal,false,false,false,s.fog_enabled,false,w)
	assert(r!=null);return s._foot_route_ticks(r,false)

func pending_actor()->int:
	return g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending","")=="shovel" and w.get("personal_rubble_target",Vector2i(-1,-1))==target)
func work_actor()->int:
	return g.sim.workers.find_custom(func(w):return w.target==target and w.state in ["moving","digging"])
func mineral_count()->Array:
	return [g.sim.ore,g.sim.crystals,g.sim.delivered_crystals]

func normal_mine(p:Vector2i):
	clock_until("reveal real expedition target "+str(p),func():return g.sim.revealed.has(p),65.)
	await ordinary_click(p);assert(g.sim.queued.has(p))
	clock_until("physical excavation "+str(p),func():return not g.sim.queued.has(p),100.)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args();var frozen:bool="m09" in a;var mission:String="m09" if frozen else "m05";target=Vector2i(7,13) if frozen else Vector2i(5,6)
	if "fresh" in a or "baseline" in a or "plain" in a:
		await launch_row(8 if frozen else 4,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;listen()
	assert(g.current_id==mission and s.resource_priority.get("field_rubble_shovel",false) and s.resource_priority.get("personal_rubble_order",false) and not s.failed and not s.finished)
	if "fresh" in a or "baseline" in a or "plain" in a:
		assert(s.rubble_depth.get(target,0)==0 and s.active_worker_count()==3 and s.workers.all(func(w):return w.tools==["drill"]))
		# Use an actual ordinary movement command to put the chosen porter
		# farther from both the depot and mound while natural falls accrue.
		var i:=2;var w:Dictionary=s.workers[i];var far:=Vector2i(1,15) if frozen else Vector2i(1,12)
		assert(s.cells[far]=="floor" and s.revealed.has(far))
		await hold_click(i);await click_right(far)
		assert(w.state=="direct_move" and w.target==far and not s.queued.has(target))
		clock_until("chosen miner actually walks to far staging tile",func():return w.state=="idle" and w.cell==far,35.)
		clock_until("three actual authored natural falls at mound",func():return s.rubble_depth.get(target,0)==3,65.)
		assert(rises==([96,201,306] if frozen else [360,630,900]),str(rises))
		assert(s.workers.all(func(k):return k.state=="idle" and not k.tools.has("shovel")) and s.active_worker_count()==3 and s.revealed.has(target))
		if not frozen:assert(s.rubble_depth.get(Vector2i(6,7),0)==2)
		var nearest:=closest_at_store();assert(nearest>=0 and nearest!=i)
		var near_ticks:=route_ticks(nearest,s.base);var far_ticks:=route_ticks(i,s.base)
		assert(far_ticks>near_ticks and route_ticks(i,target)>route_ticks(nearest,target))
		if "plain" in a:
			await hold_click(i);await click_right(target)
			assert(w.state=="direct_move" and w.target==target and not s.queued.has(target) and not w.tools.has("shovel"))
			clock_until("ordinary RMB still physically walks onto rubble",func():return w.state=="idle" and w.cell==target,55.)
			assert(s.rubble_depth[target]==3 and releases.is_empty() and not w.tools.has("shovel"))
			print("PERSONAL_RUBBLE_PLAIN_MOVE_OK ",mission," ordinary RMB remains movement only; all 3 layers retained");quit();return
		if "baseline" in a:
			await ordinary_click(target);assert(s.queued.has(target))
			clock_until("ordinary LMB dispatches nearest shovel picker",func():return s.workers.any(func(k):return k.state=="fetching_tool" and k.get("tool_pending")=="shovel"),4.)
			assert(s.workers[nearest].state=="fetching_tool" and w.state=="idle" and pending_actor()==-1 and s.rubble_depth[target]==3)
			print("PERSONAL_RUBBLE_TEAM_BASELINE_OK ",mission," ordinary LMB chooses near ",nearest," vs far ",i," depot time ",near_ticks,"/",far_ticks);quit();return
		await hold_click(i);await ctrl_rubble(target)
		assert(pending_actor()==i and w.target==s.base and w.state=="fetching_tool" and w.path.back()==s.base and not w.tools.has("shovel") and s.queued.count(target)==1 and s.rubble_depth[target]==3)
		assert(s.workers[nearest].state=="idle" and s.workers.filter(func(k):return k.get("tool_pending","")=="shovel").size()==1)
		# A different selected worker cannot steal the personalized token
		# from the porter already walking for the tool.
		await hold_click(nearest)
		var before:Array=[s.workers.duplicate(true),s.queued.duplicate(),mineral_count(),s.revealed.duplicate(true),s.elapsed_ticks]
		await ctrl_rubble(target)
		assert(before==[s.workers,s.queued,mineral_count(),s.revealed,s.elapsed_ticks] and pending_actor()==i and s.workers[nearest].state=="idle")
		clock_until("chosen far porter genuinely walking to Tool Store",func():return w.state=="fetching_tool" and w.pos.distance_to(Vector2(w.cell))>.08,20.)
		assert(w.get("personal_rubble_target")==target and s.rubble_depth[target]==3 and releases.is_empty())
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id==mission and slot.state.resource_priority.get("personal_rubble_order",false) and slot.state.workers[i].personal_rubble_target==target and slot.state.workers[i].path==w.path and slot.state.workers[i].pos==w.pos and slot.state.rubble_depth[target]==3)
		print("PERSONAL_RUBBLE_PICKUP_PENDING_OK ",mission," natural falls ",rises," selected far ",i," not near ",nearest," depot ticks ",near_ticks,"/",far_ticks," no claim theft, saved physical inbound ",w.pos);quit();return

	if "pickup" in a:
		var i:=pending_actor();assert(i>=0)
		var w:Dictionary=s.workers[i];var slot:=Save.read_slot()
		assert(w.pos==slot.state.workers[i].pos and w.path==slot.state.workers[i].path and s.elapsed_ticks==slot.state.elapsed_ticks and s.rubble_depth[target]==3 and not w.tools.has("shovel"))
		clock_until("same specifically selected miner obtains actual shovel at depot",func():return w.tools.has("shovel"),40.)
		assert(w.cell.distance_to(s.base)<=1. and w.tools==["drill","shovel"] and s.rubble_depth[target]==3 and releases.is_empty() and not w.has("personal_rubble_target"))
		var received:int=s.elapsed_ticks
		assert(work_actor()==i and w.has("tools") and s.workers.filter(func(k):return k.tools.has("shovel")).size()==1)
		clock_until("exactly one real removed layer from selected miner",func():return s.rubble_depth.get(target,0)==2,45.)
		assert(releases.size()==1 and work_actor()==i and w.tools.has("shovel") and not w.has("personal_rubble_target"))
		key(KEY_F5);var checkpoint:=Save.read_slot()
		assert(checkpoint.state.rubble_depth[target]==2 and checkpoint.state.workers[i].target==target and checkpoint.state.workers[i].tools.has("shovel") and not checkpoint.state.workers[i].has("personal_rubble_target"))
		print("PERSONAL_RUBBLE_FIRST_LAYER_OK ",mission," selected ",i," pickup tick ",received,", first release tick ",s.elapsed_ticks," exact two remaining");quit();return

	assert("finish" in a)
	var i:=work_actor();assert(i>=0)
	var w:Dictionary=s.workers[i];var saved:=Save.read_slot()
	assert(w.pos==saved.state.workers[i].pos and w.progress==saved.state.workers[i].progress and s.elapsed_ticks==saved.state.elapsed_ticks and s.rubble_depth[target]==2 and w.tools.has("shovel"))
	clock_until("same selected shovel porter finishes final two real layers",func():return s.cells[target]=="floor",35.)
	assert(releases.size()==2 and not s.rubble_depth.has(target) and not s.queued.has(target) and s.workers.filter(func(k):return k.tools.has("shovel")).size()==1 and w.tools.has("shovel"))
	if not frozen:
		assert(s.rubble_depth.get(Vector2i(6,7),0)==2)
		for p in [Vector2i(4,8),Vector2i(8,7),Vector2i(12,5),Vector2i(15,12),Vector2i(11,3),Vector2i(12,8),Vector2i(13,12)]:await normal_mine(p)
		clock_until("actual four deliveries",func():return s.delivered_crystals==4,130.);assert(not s.finished)
		await normal_mine(Vector2i(20,12));clock_until("actual fifth delivery completes ordinary M05",func():return s.finished,180.)
		assert(s.delivered_crystals==5 and not s.failed)
	else:
		await ordinary_click(Vector2i(8,13));clock_until("actual first breach with oxygen flowing normally",func():return s.revealed.has(Vector2i(17,14)),65.)
		await ordinary_click(Vector2i(17,14));clock_until("actual worker reaches Tunnel Transport, not just sight",func():return s.finished,100.)
		assert(s.recovered_vehicle and s.workers.any(func(k):return k.cell==s.recover_cell) and not s.failed and s.oxygen_remaining>0.)
	print("PERSONAL_RUBBLE_CAMPAIGN_WIN_OK ",mission," exact final layers ",releases," physical selected ",i," actual victory air ",s.oxygen_remaining," tick ",s.elapsed_ticks);quit()

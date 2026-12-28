extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const WALL:=Vector2i(4,4)
const SEAM:=Vector2i(4,7)
const NEXT:=Vector2i(11,2)

func driller_at(p:Vector2i)->int:
	return g.sim.workers.find_custom(func(w):return w.target==p and w.state=="digging" and w.path.is_empty() and w.progress>0.)
func steps(n:int):
	for f in n:g._process(1./30.);frame+=1
func hold_click(i:int):
	var w:Dictionary=g.sim.workers[i];g.world.focus_cell(w.cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i));g._process(0.);await process_frame
func speed_controls(target:float):
	var label:String="+" if target>g.speed else "−"
	for step in 6:
		if g.speed==target:return
		var b:Button
		for control:Button in g.hud._flight_buttons:
			if control.text==label:b=control;break
		assert(b!=null and b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
	assert(g.speed==target)
func aim(p:Vector2i)->Vector2:
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,angle);g.world.render(g.sim,0.)
		var at:=screen_cell(p)
		if at.is_finite() and Rect2(330,120,570,360).has_point(at):return at
	return Vector2.INF
func click_right(p:Vector2i):
	var at:=aim(p);assert(at.is_finite(),"Visible right-click target "+str(p))
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	g._process(0.);await process_frame
func click_map(p:Vector2i):
	var at:=aim(p);assert(at.is_finite(),"Visible map target "+str(p))
	input_click(at);g._process(0.);await process_frame
func drag_btn(pos:Vector2,down:bool):
	var e:=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func group_select(i:int,j:int)->bool:
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(Vector2i(5,6),10.,angle);g.world.render(g.sim,0.)
		var points:Array=[]
		for index in [i,j]:
			for h in [.42,.6,.23]:
				var p:Vector2=g.world.cam.unproject_position(g.world.miners[index].global_position+Vector3.UP*h)
				g.world._pick(p)
				if not g.world._is_crew_pointer_blocked(p) and g.world._pick_miner(p,g.world._pick_distance_sq,index)==index:
					points.append(p);break
		if points.size()!=2:continue
		for padding in [12.,24.,40.,55.]:
			var box:=Rect2(points[0],Vector2.ZERO).expand(points[1]).grow(padding)
			if not root.get_visible_rect().encloses(box):continue
			for corner in [0,1,2,3]:
				var start:=Vector2(box.position.x if corner in [0,2] else box.end.x,box.position.y if corner in [0,1] else box.end.y)
				var end:=Vector2(box.end.x if corner in [0,2] else box.position.x,box.end.y if corner in [0,1] else box.position.y)
				if g.world._is_crew_pointer_blocked(start) or g.world._is_crew_pointer_blocked(end):continue
				var c:Vector2i=g.world._pick(start)
				if g.world._pick_miner(start,g.world._pick_distance_sq)>=0 or g.sim.cells.get(c,"") in ["dirt","wall","hard_rock","crystal","ore","rubble"] or g.sim.structures.has(c) or g.sim.roads.has(c):continue
				drag_btn(start,true)
				var drag:=InputEventMouseMotion.new();drag.position=end;drag.global_position=end;drag.relative=end-start;drag.button_mask=MOUSE_BUTTON_MASK_LEFT;root.push_input(drag,true)
				drag_btn(end,false)
				if i in g.world.crew_box_indices and j in g.world.crew_box_indices:return true
	return false

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "m03" in a:await launch_row(2,true)
	elif "fresh" in a:await launch_row(0,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	if "m03" in a:
		assert(g.current_id=="m03" and s.resource_priority.get("selection_hold",false) and g.completed.has("m01"))
		var wall:=Vector2i(6,3);var south:=Vector2i(3,7)
		# Let the two authored falls happen naturally before touching their
		# ordinary rock source, then cut it without a brace or special tool.
		clock_until("ordinary M03 two authored fall layers",func():return s.rubble_depth.get(Vector2i(6,4),0)>=2,30.)
		assert(s.cells[wall]=="wall" and not s.reinforced_walls.has(wall) and (not s.fog_enabled or s.revealed.has(wall)),str([s.cells[wall],s.fog_enabled,s.reinforced_walls.has(wall),s.revealed.has(wall)]))
		await click_map(wall);await click_map(south)
		clock_until("real M03 ordinary face starts drilling",func():return driller_at(wall)>=0,40.)
		var index:=driller_at(wall);var worker:Dictionary=s.workers[index]
		await hold_click(index);assert(s.is_selected_driller_held(index))
		var depth:float=worker.progress;var start:int=s.elapsed_ticks;steps(18)
		assert(s.is_selected_driller_held(index) and worker.progress==depth and s.elapsed_ticks>start)
		await click_map(s.base);assert(g._selected_structure==s.base and not s.is_selected_driller_held(index))
		steps(6);assert(worker.progress>depth and worker.target==wall and s.queued.has(wall))
		clock_until("same ordinary M03 wall completes after selecting the building",func():return s.cells[wall] in ["floor","rubble"],45.)
		for c in [Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:
			if s.cells[c]=="crystal" and not s.queued.has(c):await click_map(c)
		clock_until("actual M03 five crystals after temporary selection",func():return s.finished and s.crystals==5,180.)
		assert(not s.failed)
		print("M03_SELECTED_DRILL_BUILDING_RELEASE_OK two real falls, ordinary held cut ",depth," resumes upon actual building choice; 5/5 victory");quit();return
	assert(g.current_id=="m01")
	if "fresh" in a:
		assert(s.resource_priority.get("selection_hold",false) and not s.revealed.has(s.base))
		await click_map(WALL);await click_map(SEAM)
		clock_until("two real driller contacts on separate actual walls",func():return driller_at(WALL)>=0 and driller_at(SEAM)>=0,20.)
		var i:=driller_at(WALL);var j:=driller_at(SEAM);assert(i!=j)
		var w:Dictionary=s.workers[i];var other:Dictionary=s.workers[j]
		await hold_click(j)
		assert(not s.is_selected_driller_held(j),"Mineral seam is not an ordinary cancellable cut")
		assert(g._selected_miner==j)
		await hold_click(i)
		assert(g._selected_miner==i and s.is_selected_driller_held(i) and not s.is_selected_driller_held(j))
		assert(w.progress>0. and w.target==WALL and w.path.is_empty() and w.state=="digging" and s.queued.has(WALL) and s.cells[WALL]=="wall")
		var cut:float=w.progress;var position:Vector2=w.pos;var start:int=s.elapsed_ticks;var other_progress:float=other.progress
		g._sync_active_work_foley(0.);assert(not g._drill_contacts.has(i) and g._drill_contacts.has(j))
		steps(24)
		assert(s.elapsed_ticks>start and w.progress==cut and w.pos==position and other.progress>other_progress and s.is_selected_driller_held(i))
		var normal_ticks:int=s.elapsed_ticks-start;var progress_after_1x:float=other.progress
		await speed_controls(2.0);assert(s.is_selected_driller_held(i))
		var fast_start:int=s.elapsed_ticks;steps(12)
		assert(s.elapsed_ticks-fast_start>=normal_ticks-1 and s.elapsed_ticks-fast_start<=normal_ticks+1 and w.progress==cut and w.pos==position and other.progress>progress_after_1x)
		g._sync_active_work_foley(0.);assert(not g._drill_contacts.has(i) and g._drill_contacts.has(j))
		var pause_tick:int=s.elapsed_ticks;var other_before_pause:float=other.progress
		key(KEY_SPACE);steps(30);assert(g.paused and s.elapsed_ticks==pause_tick and w.progress==cut and other.progress==other_before_pause and s.is_selected_driller_held(i));key(KEY_SPACE)
		await speed_controls(1.0);assert(not g.paused and s.is_selected_driller_held(i))
		# Invalid pointer command to solid, currently cut wall leaves the
		# same actual claim and the same unfinished depth.
		await click_right(WALL)
		assert(s.is_selected_driller_held(i) and w.progress==cut and w.target==WALL and s.queued.has(WALL) and w.state=="digging")
		# A real drag rectangle, not a series of individual clicks, releases
		# selection but must not claim either miner's active job.
		assert(group_select(i,j))
		assert(not s.is_selected_driller_held(i) and not s.is_selected_driller_held(j))
		steps(6);assert(w.progress>cut and w.target==WALL and s.queued.has(WALL))
		var resumed:float=w.progress
		await hold_click(i);assert(s.is_selected_driller_held(i))
		await hold_click(j);assert(not s.is_selected_driller_held(i) and not s.is_selected_driller_held(j))
		steps(6);assert(w.progress>resumed and w.target==WALL and s.queued.has(WALL) and not s.revealed.has(s.base))
		await hold_click(i);assert(s.is_selected_driller_held(i))
		var final_cut:float=w.progress;var saved_tick:int=s.elapsed_ticks
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m01" and slot.state.resource_priority.get("selection_hold",false) and slot.state.workers[i].target==WALL and slot.state.workers[i].progress==final_cut and slot.state.elapsed_ticks==saved_tick)
		assert(s.is_selected_driller_held(i) and not s.revealed.has(s.base) and w.state=="digging")
		print("M01_SELECTED_DRILL_HOLD_OK held cut ",cut," exact across 1X/2X/Pause and invalid RMB; other seam ",other_progress,"→",progress_after_1x,"; group + another miner release; F5 held cut ",final_cut," at tick ",saved_tick);quit();return

	if "legacy" in a:
		assert(not s.resource_priority.has("selection_hold"))
		var face:=WALL if s.cells[WALL]=="wall" else NEXT
		if driller_at(face)<0:
			await click_map(face);clock_until("archived M01 performs genuine ordinary mining",func():return driller_at(face)>=0,40.)
		var index:=driller_at(face);var worker:Dictionary=s.workers[index];var old:float=worker.progress
		await hold_click(index);steps(6)
		assert(not s.is_selected_driller_held(index) and worker.progress>old and worker.target==face)
		print("M01_SELECTED_DRILL_HISTORY_OK old continuation selection does not interrupt work");quit();return
	var i:=driller_at(WALL);assert(i>=0)
	var w:Dictionary=s.workers[i]
	assert(s.resource_priority.get("selection_hold",false))
	var saved:=Save.read_slot();assert(w.progress==saved.state.workers[i].progress and s.elapsed_ticks==saved.state.elapsed_ticks and w.target==WALL and not s.is_selected_driller_held(i),str([w.progress,saved.state.workers[i].progress,s.elapsed_ticks,saved.state.elapsed_ticks,s.is_selected_driller_held(i)]))
	var cut:float=w.progress
	if "redirect" in a:
		await hold_click(i);assert(s.is_selected_driller_held(i))
		await click_right(WALL);assert(s.is_selected_driller_held(i) and w.progress==cut)
		var dest:=Vector2i(3,6);assert(s.cells[dest]=="floor" and s.revealed.has(dest))
		await click_right(dest)
		assert(not s.is_selected_driller_held(i) and w.state=="direct_move" and w.target==dest and s.queued.has(WALL) and s.assisted_drill_work.get(WALL,-1.)==cut)
		clock_until("selected miner genuinely walks to his new dry destination",func():return w.cell==dest,30.)
		assert(w.cell==dest and not s.is_selected_driller_held(i))
		clock_until("ordinary queue resumes and gate really opens",func():return s.revealed.has(s.base),45.)
		assert(s.cells[WALL]!="wall" and not s.assisted_drill_work.has(WALL))
		print("M01_SELECTED_DRILL_REDIRECT_OK invalid wall kept hold, valid personal dry move retained exact cut ",cut," in wall ledger and real excavation later completed");quit();return
	assert("win" in a)
	steps(6);assert(w.target==WALL and w.progress>cut and not s.is_selected_driller_held(i))
	clock_until("same saved ordinary cut really opens the depot",func():return s.revealed.has(s.base),35.)
	# A loaded miner is not this optional hold scope either. Let his
	# single actual delivery complete normally once selected.
	clock_until("seam pickup starts real carried crystal route",func():return s.workers.any(func(k):return k.state=="hauling" and k.cargo=="crystal"),45.)
	var j:int=s.workers.find_custom(func(k):return k.state=="hauling" and k.cargo=="crystal")
	var units:int=s.crystals;await hold_click(j);assert(not s.is_selected_driller_held(j) and s.workers[j].cargo=="crystal")
	clock_until("chosen physical carrier still delivers actual crystal",func():return s.crystals>units,45.)
	for c in [Vector2i(3,2),Vector2i(8,3),Vector2i(7,2),Vector2i(7,6)]:
		if s.cells[c] in ["crystal","ore"] and not s.queued.has(c):await click_map(c)
	clock_until("actual three early crystals collected",func():return s.crystals==3 and s.queued.is_empty(),150.)
	await click_map(NEXT);clock_until("ordinary eastern gate really opens",func():return s.revealed.has(Vector2i(15,2)),60.)
	for c in [Vector2i(15,2),Vector2i(18,3)]:await click_map(c)
	clock_until("actual five crystals victory after cold",func():return s.finished,160.)
	assert(s.crystals==5 and not s.failed and s.workers.size()==3)
	print("M01_SELECTED_DRILL_COLD_WIN_OK F5 retained exact physical cut ",cut," without retained UI selection; resumed work and actual loaded miner unaffected; 5/5 victory");quit()

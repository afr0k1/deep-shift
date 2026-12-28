extends "res://tests/selected_driller_hold_frontend_test.gd"
# Ordinary team click versus individual hard assignment. Every source state
# arrives via an existing campaign/menu InputEvent path; no fixture patching.
func nearest_pair(target:Vector2i)->Array:
	var s=g.sim;var nearest:=-1;var far:=-1;var low:=2147483647;var high:=-1
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		if w.state!="idle" or w.vehicle!="" or not w.tools.has("drill"):continue
		var path=s._route(w.cell,target,true,false,false,s.fog_enabled,false,w)
		if path==null:continue
		var ticks:int=s._foot_route_ticks(path,false)
		if ticks<low:nearest=i;low=ticks
		if ticks>high:far=i;high=ticks
	assert(nearest>=0 and far>=0 and nearest!=far and high>low)
	return [nearest,far,low,high]
func snapshot_jobs()->Array:
	return [g.sim.queued.duplicate(),g.sim.workers.duplicate(true),g.sim.revealed.duplicate(true),g.sim.ore,g.sim.crystals,g.sim.elapsed_ticks]
func selected_personal(i:int,target:Vector2i):
	await hold_click(i);assert(g._selected_miner==i)
	await click_right(target)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "m03" in a or "m03_brace" in a:await launch_row(2,true)
	elif "baseline" in a or "personal" in a:await launch_row(0,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	if "m03" in a or "m03_brace" in a:
		assert(g.current_id=="m03" and s.resource_priority.get("personal_wall_order",false) and g.completed.has("m01"))
		var wall:=Vector2i(6,3)
		if "m03_brace" in a:
			# A live hammer request and then a physically braced wall remain
			# outside the fresh personal-cut scope, even with usable drills.
			key(KEY_H);await click_map(wall);key(KEY_1)
			clock_until("ordinary manual brace creates an actual hammer run",func():return s.workers.any(func(k):return k.state=="fetching_tool" or k.state=="reinforcing"),45.)
			var free:int=s.workers.find_custom(func(k):return k.state=="idle" and k.tools.has("drill"));assert(free>=0)
			await hold_click(free);var before:=snapshot_jobs();await click_right(wall)
			assert(snapshot_jobs()==before and not s.queued.has(wall) and s.workers[free].state=="idle")
			clock_until("real hammer reaches and braces wall",func():return s.reinforced_walls.has(wall),60.)
			await hold_click(free);before=snapshot_jobs();await click_right(wall)
			assert(snapshot_jobs()==before and not s.queued.has(wall) and s.reinforced_walls.has(wall))
			print("M03_PERSONAL_WALL_PROTECTED_BRACE_OK live hammer work and later real reinforced wall reject personal drill without cancellation");quit();return
		clock_until("both authored M03 falls occur physically",func():return s.rubble_depth.get(Vector2i(6,4),0)>=2,30.)
		var pair:=nearest_pair(wall);var near:int=pair[0];var far:int=pair[1];var w:Dictionary=s.workers[far]
		await selected_personal(far,wall)
		assert(w.target==wall and w.state=="moving" and s.workers[near].state=="idle" and s.queued.count(wall)==1)
		clock_until("actual far chosen worker crosses M03 floor/rubble to ordinary face",func():return w.state=="digging" and w.progress>0.,55.)
		assert(w.cell.distance_squared_to(wall)==1 and w.target==wall)
		await click_map(s.base);assert(g._selected_structure==s.base)
		await hold_click(far);var cut:float=w.progress;assert(s.is_selected_driller_held(far));steps(8);assert(w.progress==cut)
		await click_map(s.base);assert(g._selected_structure==s.base and not s.is_selected_driller_held(far))
		clock_until("same individually chosen M03 worker really completes its wall",func():return s.cells[wall] in ["floor","rubble"],50.)
		for c in [Vector2i(3,7),Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:await click_map(c)
		clock_until("actual five crystals after M03 personal route",func():return s.finished and s.crystals==5,180.)
		assert(not s.failed)
		print("M03_PERSONAL_WALL_FULL_WIN_OK two natural falls, deliberately chosen far ",far," vs near ",near,", physical route plus selected hold/bldg release; 5/5 actual crystals");quit();return
	assert(g.current_id=="m01")
	if "baseline" in a:
		assert(s.resource_priority.get("personal_wall_order",false))
		var pair:=nearest_pair(WALL);var nearest:int=pair[0];var far:int=pair[1]
		await click_map(WALL)
		clock_until("ordinary team wall click dispatches closest eligible miner",func():return s.workers.any(func(k):return k.target==WALL),10.)
		assert(s.workers[nearest].target==WALL and s.workers[far].state=="idle" and s.queued.count(WALL)==1)
		print("M01_PERSONAL_WALL_AB_TEAM_OK ordinary LMB chooses nearest ",nearest," vs far ",far," physical route ticks ",pair[2],"/",pair[3]);quit();return
	if "personal" in a:
		assert(s.resource_priority.get("personal_wall_order",false) and not s.revealed.has(s.base))
		var pair:=nearest_pair(WALL);var nearest:int=pair[0];var far:int=pair[1];var w:Dictionary=s.workers[far]
		var start_cell:Vector2i=w.cell
		# A personal command is not permission to mine a mineral seam. The
		# same recognizably visible crystal is still available via team LMB.
		await hold_click(far);var untouched:=snapshot_jobs();await click_right(SEAM)
		assert(snapshot_jobs()==untouched and s.workers[far].state=="idle" and not s.queued.has(SEAM))
		await click_right(WALL)
		assert(w.target==WALL and w.state=="moving" and w.path.size()>=2 and w.path.back().distance_squared_to(WALL)==1 and s.queued.count(WALL)==1)
		assert(s.workers[nearest].state=="idle" and s.workers.filter(func(k):return k.target==WALL).size()==1)
		# A different selected worker cannot steal the first miner's claim.
		await hold_click(nearest);var claimed:=snapshot_jobs();await click_right(WALL)
		assert(snapshot_jobs()==claimed and s.workers[far].target==WALL and s.workers[nearest].state=="idle")
		clock_until("personally assigned distant miner physically walks to the gate",func():return w.state=="moving" and w.cell!=start_cell and w.pos.distance_to(Vector2(w.cell))>.08,20.)
		assert(w.target==WALL and w.path.back().distance_squared_to(WALL)==1 and not s.revealed.has(s.base) and w.progress==0.)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m01" and slot.state.resource_priority.get("personal_wall_order",false) and slot.state.workers[far].target==WALL and slot.state.workers[far].state=="moving" and slot.state.workers[far].pos==w.pos and slot.state.queued.count(WALL)==1)
		print("M01_PERSONAL_WALL_AB_PERSONAL_OK actual selected far miner ",far," from ",start_cell," now at ",w.pos," compared near ",nearest,", route ticks ",pair[2],"/",pair[3]," denied seam and duplicate claim, F5 midroute");quit();return
	if "legacy" in a:
		assert(s.resource_priority.get("selection_hold",false) and not s.resource_priority.has("personal_wall_order"))
		clock_until("genuine #56 ordinary work opens depot",func():return s.revealed.has(s.base),45.)
		clock_until("original crew returns to idle",func():return s.workers.all(func(k):return k.state=="idle"),65.)
		assert(s.revealed.has(NEXT) and s.cells[NEXT]=="wall")
		var index:int=s.workers.find_custom(func(k):return k.state=="idle")
		await hold_click(index);var untouched:=snapshot_jobs();await click_right(NEXT)
		assert(snapshot_jobs()==untouched and not s.queued.has(NEXT))
		await click_map(NEXT);clock_until("historical team click still opens same gate",func():return s.cells[NEXT] in ["floor","rubble"],65.)
		print("M01_PERSONAL_WALL_HISTORIC_OK prior #56 selection hold still present; no new personal wall order retroactively and team cut opens real gate");quit();return
	assert(s.resource_priority.get("personal_wall_order",false) and s.resource_priority.get("selection_hold",false))
	if "read" in a:
		var slot:=Save.read_slot()
		var i:int=s.workers.find_custom(func(k):return k.target==WALL and k.state=="moving");assert(i>=0)
		var w:Dictionary=s.workers[i]
		assert(w.pos==slot.state.workers[i].pos and w.path==slot.state.workers[i].path and s.elapsed_ticks==slot.state.elapsed_ticks and s.workers.filter(func(k):return k.target==WALL).size()==1)
		clock_until("same exact cold selected claim physically contacts gate",func():return w.state=="digging" and w.progress>0.,35.)
		assert(w.cell.distance_squared_to(WALL)==1 and w.target==WALL and w.path.is_empty() and not s.revealed.has(s.base))
		# On arrival the previous selection is gone, but a fresh selection
		# holds this ordinary wall, without harming the physical claim.
		assert(not s.is_selected_driller_held(i));await hold_click(i);assert(s.is_selected_driller_held(i))
		var cut:float=w.progress;steps(9);assert(w.progress==cut)
		var other:int=s.workers.find_custom(func(k):return not is_same(k,w) and k.state=="idle")
		assert(other>=0);await hold_click(other);steps(9);assert(w.progress>cut and w.target==WALL)
		clock_until("same personally assigned miner genuinely completes the original gate",func():return s.revealed.has(s.base),50.)
		assert(s.cells[WALL]!="wall" and not s.queued.has(WALL) and s.revealed.has(NEXT))
		await click_map(SEAM);clock_until("one actual loose crystal is carried toward store",func():return s.workers.any(func(k):return k.cargo=="crystal" and k.state=="hauling"),45.)
		var carrier:int=s.workers.find_custom(func(k):return k.cargo=="crystal" and k.state=="hauling")
		await hold_click(carrier)
		var jobs:=snapshot_jobs();await click_right(NEXT)
		assert(snapshot_jobs()==jobs and not s.queued.has(NEXT) and s.workers[carrier].cargo=="crystal")
		clock_until("protected loaded miner delivers actual crystal once",func():return s.crystals==1,70.)
		clock_until("all workers free before another explicit personal assignment",func():return s.workers.all(func(k):return k.state=="idle"),35.)
		# Move an explicitly selected miner back south, so personal order to
		# the eastern gateway has a genuinely worse route than idle others.
		var target:=Vector2i(3,6);var candidate:int=s.workers.find_custom(func(k):return k.cell!=target and k.state=="idle")
		await selected_personal(candidate,target)
		clock_until("chosen miner walks normally to southern staging tile",func():return s.workers[candidate].cell==target and s.workers[candidate].state=="idle",50.)
		var pair:=nearest_pair(NEXT);var far:int=pair[1];var nearest:int=pair[0]
		await selected_personal(far,NEXT)
		assert(s.workers[far].target==NEXT and s.workers[far].state=="moving" and s.workers[nearest].state=="idle" and s.queued.count(NEXT)==1)
		clock_until("second selected miner genuinely approaching eastern gateway",func():return s.workers[far].state=="moving" and s.workers[far].pos.distance_to(Vector2(s.workers[far].cell))>.08,20.)
		key(KEY_F5);var late:=Save.read_slot()
		assert(late.state.workers[far].target==NEXT and late.state.workers[far].state=="moving" and late.state.workers[far].path==s.workers[far].path)
		print("M01_PERSONAL_WALL_COLD_AND_SECOND_OK first cold far claim completed; selected hauler protected and credit1; second explicit far ",far," vs nearest ",nearest," ticks ",pair[2],"/",pair[3]," saved in actual walk");quit();return
	assert("win" in a and s.crystals==1)
	var i:int=s.workers.find_custom(func(k):return k.target==NEXT and k.state=="moving");assert(i>=0)
	var w:Dictionary=s.workers[i];var saved:=Save.read_slot()
	assert(w.path==saved.state.workers[i].path and w.pos==saved.state.workers[i].pos and s.elapsed_ticks==saved.state.elapsed_ticks)
	clock_until("second cold personal assignment physically reaches and opens second gateway",func():return s.revealed.has(Vector2i(15,2)),100.)
	assert(not s.queued.has(NEXT))
	for c in [Vector2i(3,2),Vector2i(8,3),Vector2i(15,2),Vector2i(18,3)]:await click_map(c)
	clock_until("real five crystals after both physical personal orders",func():return s.finished and s.crystals==5,180.)
	assert(not s.failed and s.workers.size()==3)
	print("M01_PERSONAL_WALL_FULL_WIN_OK two actual individually claimed ordinary walls after cold saves, five real deposited crystals");quit()

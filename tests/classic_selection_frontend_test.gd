extends "res://tests/selected_driller_hold_frontend_test.gd"
# Native M02 mixed reserve. Isolated QA unlocks only the mission menu.
const POOL:=Campaign.PATH_TO_POWER_RESERVE
const GATE:=Campaign.PATH_TO_POWER_GATE
const BLOCKED:=Vector2i(12,7)
const SNAPSHOT_KEYS:=["state","target","cell","pos","path","progress","cargo","cargo_units","pile_cell","pile_kind"]

func press(b:Button):
	assert(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame

func snap(i:int)->Array:
	var data:Array=[]
	for k in SNAPSHOT_KEYS:
		var v:Variant=g.sim.workers[i][k]
		data.append(v.duplicate(true) if v is Array or v is Dictionary else v)
	return data

func collect()->int:
	return g.sim.workers.find_custom(func(w):return w.state=="collecting" and w.pile_cell==POOL and w.pile_kind=="crystal" and not w.path.is_empty())

func carry()->int:
	return g.sim.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal" and w.cargo_units==["crystal"] and not w.path.is_empty())

func active_other(i:int)->int:
	for j in g.sim.workers.size():
		if j!=i and not g.sim.workers[j].path.is_empty() and g.sim.workers[j].state in ["collecting","hauling","moving","direct_move"]:return j
	return -1

func toggle_auto():
	if not g.hud._auto_button.is_visible_in_tree():await press(g.hud._job_disclosure)
	await press(g.hud._auto_button);g._process(0.)

func classic_setting(value:bool):
	key(KEY_F10);await process_frame;assert(g.graphics_menu.visible)
	assert(g.graphics_menu._classic_selection_hold.button_pressed!=value)
	await press(g.graphics_menu._classic_selection_hold)
	assert(g.graphics_menu._classic_selection_hold.button_pressed==value)
	await press(g.graphics_menu._apply)
	assert(g.graphics.snapshot().classic_selection_hold==value)
	await press(g.graphics_menu._back);assert(not g.graphics_menu.visible)

func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds166-classic-native"))
	var phase:=OS.get_cmdline_user_args()[0]
	if phase in ["write","legacy","opt_personal"]:
		var cfg:=ConfigFile.new()
		assert(not FileAccess.file_exists("user://campaign.cfg"))
		cfg.set_value("campaign","completed",["m01"] if phase=="write" else ["m01","m02"])
		assert(cfg.save("user://campaign.cfg")==OK)
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var s=g.sim
	if phase=="write":
		assert(not g.graphics.snapshot().classic_selection_hold)
		await launch_row(1,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m02" and s.auto_collect and not s.revealed.has(POOL))
		await toggle_auto();assert(not s.auto_collect)
		await click_map(GATE)
		clock_until("M02 actual breach exposes mixed crystal reserve",func():return s.revealed.has(POOL) and s.workers.all(func(w):return w.state=="idle"),150.)
		assert(s.piles[POOL].crystal==2 and s.delivered_crystals==0)
		# Ordinary auto-collect can reserve all three miners; two real crystals.
		await toggle_auto();assert(s.auto_collect)
		clock_until("two actual reserved crystal jobs",func():return s.workers.filter(func(w):return w.state=="collecting" and w.pile_cell==POOL and w.pile_kind=="crystal").size()==2,55.)
		var i:=collect();assert(i>=0)
		await hold_click(i);assert(g._selected_miner==i and not s.is_classic_worker_held(i))
		var old:=snap(i)
		steps(4);assert(snap(i)!=old and s.workers[i].state=="collecting")
		print("CLASSIC_NATIVE_DEFAULT_OFF_MOVES ",i,s.elapsed_ticks)
		await classic_setting(true)
		await hold_click(i);assert(s.is_classic_worker_held(i))
		var j:=active_other(i);assert(j>=0)
		var before:=snap(i);var other:=snap(j);var stamp:int=s.elapsed_ticks
		var reserved:int=s._available_pile(POOL).crystal
		steps(60)
		assert(s.elapsed_ticks-stamp>=30 and snap(i)==before and snap(j)!=other and s.is_classic_worker_held(i))
		assert(s.workers[i].pile_cell==POOL and s.workers[i].pile_kind=="crystal" and s._available_pile(POOL).crystal==reserved)
		var paused_stamp:int=s.elapsed_ticks;key(KEY_SPACE);steps(30)
		assert(g.paused and s.elapsed_ticks==paused_stamp and snap(i)==before and s.is_classic_worker_held(i))
		key(KEY_SPACE);assert(not g.paused)
		print("CLASSIC_NATIVE_RESERVED_HELD ",i," ticks=",s.elapsed_ticks-stamp," other=",j," reserved=",reserved)
		await hold_click(j);assert(not s.is_classic_worker_held(i) and snap(i)==before)
		steps(4);assert(snap(i)!=before)
		await hold_click(i);assert(s.is_classic_worker_held(i))
		var blocked_before:=snap(i)
		assert(s.cells[BLOCKED]=="crystal" and s.revealed.has(BLOCKED))
		await click_right(BLOCKED)
		assert(not s.is_classic_worker_held(i) and snap(i)==blocked_before)
		steps(4);assert(snap(i)!=blocked_before)
		print("CLASSIC_NATIVE_DESELECT_AND_INVALID_RESUME ",i," route=",s.workers[i].path)
		await hold_click(i);assert(s.is_classic_worker_held(i) and s.workers[i].state=="collecting")
		var physical:Vector2=s.workers[i].pos;var ccount:int=s.piles[POOL].crystal;var availability:int=s._available_pile(POOL).crystal
		var dest:Vector2i=s.base
		if s.workers[i].cell==dest:dest=Vector2i(2,3)
		assert(s._route(s.workers[i].cell,dest,false,false,false,true)!=null)
		await click_right(dest)
		assert(not s.is_classic_worker_held(i) and s.workers[i].state=="direct_move" and s.workers[i].target==dest and s.workers[i].pos==physical)
		assert(s.workers[i].cargo=="" and s.workers[i].pile_cell==s.NONE and s.piles[POOL].crystal==ccount and s._available_pile(POOL).crystal==availability+1)
		print("CLASSIC_NATIVE_REACHABLE_REDIRECT ",i," destination=",dest," reservation returned")
		clock_until("real crystal picked up and carried",func():return carry()>=0,100.)
		var k:=carry();await hold_click(k);assert(s.is_classic_worker_held(k))
		var loaded:=snap(k);var delivered:int=s.delivered_crystals;var tick:int=s.elapsed_ticks
		steps(60)
		assert(s.elapsed_ticks-tick>=30 and snap(k)==loaded and s.is_classic_worker_held(k) and s.delivered_crystals>=delivered)
		# Even a valid floor click keeps a loaded ordinary delivery intact.
		await click_right(s.base);assert(not s.is_classic_worker_held(k) and snap(k)==loaded)
		steps(4);assert(snap(k)!=loaded and s.workers[k].cargo=="crystal")
		await hold_click(k);assert(s.is_classic_worker_held(k))
		key(KEY_F5)
		var slot:=Save.read_slot()
		assert(slot.mission_id=="m02" and slot.state.workers==s.workers and slot.state.piles==s.piles)
		print("CLASSIC_NATIVE_LOADED_HELD_F5 ",k," tick=",s.elapsed_ticks," delivered=",s.delivered_crystals," cargo=",s.workers[k].cargo_units)
		quit();return
	if phase=="cold":
		assert(g.graphics.snapshot().classic_selection_hold)
		var slot:=Save.read_slot();assert(slot.mission_id=="m02")
		var k:int=slot.state.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal")
		assert(k>=0)
		await press(g.menu._continue_button);g.set_process(false);g._process(0.)
		assert(g.current_id=="m02" and s.workers==slot.state.workers and s.piles==slot.state.piles)
		for i in s.workers.size():assert(not s.is_classic_worker_held(i))
		var old:=snap(k);steps(4);assert(snap(k)!=old)
		clock_until("both actual crystals delivered without duplicate or rollback",func():return s.delivered_crystals>=2,180.)
		assert(s.delivered_crystals==2 and s.crystals==2 and s.piles.get(POOL,{}).get("crystal",0)==0)
		steps(100)
		assert(s.delivered_crystals==2 and s.crystals==2)
		print("CLASSIC_NATIVE_COLD_DELIVERY_OK ",s.elapsed_ticks," two crystals")
		quit();return
	if phase=="opt_personal":
		await classic_setting(true)
		await launch_row(2,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and s.resource_priority.get("personal_wall_order",false))
		var target:=Vector2i(6,3)
		clock_until("M03 actual two falls",func():return s.rubble_depth.get(Vector2i(6,4),0)>=2,35.)
		var free:int=s.workers.find_custom(func(w):return w.state=="idle" and w.tools.has("drill"))
		assert(free>=0)
		await hold_click(free)
		assert(s.is_classic_worker_held(free))
		await click_right(target)
		assert(not s.is_classic_worker_held(free) and s.workers[free].target==target and s.queued.count(target)==1)
		clock_until("ordinary personal wall order physically reached",func():return driller_at(target)==free,60.)
		await hold_click(free)
		var before:=snap(free);assert(s.is_classic_worker_held(free))
		steps(60);assert(snap(free)==before)
		await click_map(s.base)
		assert(not s.is_classic_worker_held(free))
		clock_until("same personally assigned worker opens wall",func():return s.cells[target] in ["floor","rubble"],65.)
		print("CLASSIC_NATIVE_M03_PERSONAL_ON_OK");quit();return
	assert(phase=="legacy" and not g.graphics.snapshot().classic_selection_hold)
	await launch_row(2,true);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and s.resource_priority.get("selection_hold",false))
	var wall:=Vector2i(6,3)
	clock_until("M03 ordinary authored rockfall",func():return s.rubble_depth.get(Vector2i(6,4),0)>=2,35.)
	await click_map(wall)
	clock_until("M03 ordinary actual face",func():return driller_at(wall)>=0,50.)
	var i:=driller_at(wall);await hold_click(i)
	assert(s.is_selected_driller_held(i) and not s.is_classic_worker_held(i))
	var before:=snap(i);steps(60);assert(snap(i)==before and s.is_selected_driller_held(i))
	await click_map(s.base);assert(not s.is_selected_driller_held(i))
	steps(8);assert(snap(i)!=before)
	print("CLASSIC_NATIVE_LEGACY_M03_OK default OFF original localized hold still works")
	quit()

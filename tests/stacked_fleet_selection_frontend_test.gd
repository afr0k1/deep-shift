extends "res://tests/m25_cavern_floor_cache_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	var drivers:Array=[];for i in s.workers.size():
		if s.workers[i].vehicle=="small_truck":drivers.append(i)
	if "other" in a:
		assert(g.current_id=="m17" and drivers.size()==3 and drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]) and not s.auto_collect)
		for j in drivers:pick(j);assert(not g.hud._stack_cycle.is_visible_in_tree())
		clock_until("three independently loaded M17 trucks share depot after unloading",func():return drivers.all(func(i):return s.workers[i].cell==s.base and s.workers[i].state=="idle"),90.)
		pick(drivers[0]);var t0:int=s.elapsed_ticks;var b0:int=s.crystals
		for i in [1,2,0]:await cycle(drivers[i],i+1,3)
		assert(s.elapsed_ticks==t0 and s.crystals==b0)
		print("M17_THREE_SEPARATE_HAULERS_NO_ACTION_THEN_DEPOT_CYCLE stock=",b0," t=",t0);quit();return
	if "deliver" in a:
		assert(g.current_id=="m25" and drivers.size()==5 and s.crystals==5 and counts()==[0,2,1,2] and drivers.all(func(i):return s.workers[i].state=="collecting" and s.workers[i].truck_pickup_order and s.workers[i].cell==s.base))
		clock_until("all five orders issued without moving load after cold Continue",func():return drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]),100.)
		assert(counts()==[0,0,0,0] and s.crystals==5)
		clock_until("five second receipts after close and reopen",func():return s.crystals==10 and drivers.all(func(i):return s.workers[i].cargo_units.is_empty()),100.)
		assert(s.delivered_crystals==21 and not s.finished)
		print("M25_FIVE_STACKED_ORDERS_COLD_RECEIPTS stock=",s.crystals," mined=",s.delivered_crystals," t=",s.elapsed_ticks);quit();return
	assert(g.current_id=="m25" and drivers.size()==5 and s.crystals==5 and counts()==[0,2,1,2] and not s.auto_collect)
	assert(drivers.all(func(i):return s.workers[i].cell==s.base and s.workers[i].pos==s.workers[drivers[0]].pos and s.workers[i].state=="idle"))
	pick(drivers[0]);var t:int=s.elapsed_ticks;var saved:Array=s.workers.duplicate(true)
	var at:=real_front(drivers[0]);assert(at.is_finite())
	for i in 5:input_click(at);assert(g._selected_vehicle==drivers[0])
	assert(s.elapsed_ticks==t and s.workers==saved)
	if "before" in a:
		assert(not g.hud.has_signal("stack_cycle_requested"));print("STACKED_TRUCKS_OLD_FIVE_CLICKS_SAME_DRIVER ",drivers[0]," out of ",drivers," at ",at,"; t=",t);quit();return
	var camera:Transform3D=g.world.cam.global_transform
	for i in [1,2,3,4,0]:await cycle(drivers[i],i+1,5)
	assert(s.workers==saved and g.world.cam.global_transform==camera and s.elapsed_ticks==t)
	key(KEY_SPACE);assert(g.paused and not g.pause_menu.visible)
	await cycle(drivers[1],2,5);assert(s.workers==saved and s.elapsed_ticks==t)
	key(KEY_SPACE);assert(not g.paused);pick(drivers[0])
	if "layout" in a:
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var b:Button=g.hud._stack_cycle;var r:=b.get_global_rect()
				assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(r) and g.hud._inspection.get_global_rect().grow(.7).encloses(r))
				var font:=b.get_theme_font("font");assert(font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x<b.size.x-8)
				for node in g.hud._inspection.get_children():
					if node!=b and node is Control and node.is_visible_in_tree():assert(not node.get_global_rect().intersects(r),str([size,scale_type,node.name,r,node.get_global_rect()]))
				var cur:int=drivers.find(g._selected_vehicle);var next:=(cur+1)%5;await cycle(drivers[next],next+1,5)
		assert(s.workers==saved and s.elapsed_ticks==t);print("STACK_PICKER_18_REAL_HUD_LAYOUTS");quit();return
	var targets:=[FLOOR[1],FLOOR[1],FLOOR[2],FLOOR[3],FLOOR[3]]
	for i in 5:
		if i>0:
			# Optional camera focus in the field does not change order ownership.
			if g._selected_vehicle<0:pick(drivers[0])
			while g._selected_vehicle!=drivers[i]:
				var n:=(drivers.find(g._selected_vehicle)+1)%5;await cycle(drivers[n],n+1,5)
		var b:Button=g.hud._truck_load_crystal;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g.world.truck_load_aim and not g.hud._stack_cycle.is_visible_in_tree());await point_preserving_mode(targets[i])
		assert(s.workers[drivers[i]].state=="collecting" and s.workers[drivers[i]].pile_cell==targets[i] and s.workers[drivers[i]].truck_pickup_order)
	assert(s.elapsed_ticks==t and drivers.all(func(i):return s.workers[i].cell==s.base) and counts()==[0,2,1,2] and s.crystals==5)
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M25_FIVE_OVERLAPPED_REAL_PICKUP_ORDERS_NO_SIM_TICKS t=",t," bank=5 cells=",targets);quit()
func cycle(expected:int,n:int,count:int):
	var b:Button=g.hud._stack_cycle
	assert(b.is_visible_in_tree() and not b.disabled,str([g._selected_vehicle,b.text,b.visible,g.mode]))
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g._selected_vehicle==expected and b.text=="Машина %d из %d  →"%[n,count],str([g._selected_vehicle,expected,b.text]))

func real_front(k:int)->Vector2:
	var rig:Node3D=g.world.fleets[k]
	for y in [.34,.52,.7,1.,.1]:
		for x in [0.,.20,-.20,.38,-.38]:
			for z in [0.,.22,-.22]:
				var p:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,z));var tile:Vector2i=g.world._pick(p)
				if not g.world._is_crew_pointer_blocked(p) and g.world._pick_vehicle(p,g.world._pick_distance_sq,tile)==k:return p
	return Vector2.INF

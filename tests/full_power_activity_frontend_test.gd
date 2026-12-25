extends "res://tests/m24_dual_workshop_service_frontend_test.gd"
const A:=Vector2i(2,7)
const B:=Vector2i(3,10)
const ROAD_A:=Vector2i(2,8)
const ROAD_B:=Vector2i(3,9)
const PLANT16:=Vector2i(2,8)
func full_station(cell:Vector2i,facing:Vector2i):
	g.hud.select_mode("power_station")
	assert(g.hud._dock_heading_button.visible)
	for n in 8:
		if g.world.full_power_preview and g._dock_facing==facing:break
		g.hud.dock_orientation_requested.emit()
	assert(g.world.full_power_preview and g._dock_facing==facing)
	g.world.tile_pressed.emit(cell);g._process(0.);await process_frame
	assert(g.sim.structures.get(cell,{}).get("full_power_facing")==facing,str(g.sim.message))
func activity(c:Vector2i)->Node3D:
	return g.world.buildings[c].mechanism
func state(c:Vector2i)->Array:
	var a=activity(c)
	return [a.phase,a.visible,a.bank.emission_enabled,a.bank.emission_energy_multiplier,a.cyan.emission_energy_multiplier,a.rings[0].transform,a.rings[1].transform,a.head.transform,a.rings[0].material_override.albedo_color]
func verify(c:Vector2i,active:bool):
	var a=activity(c);var b:Dictionary=g.world.buildings[c]
	assert(is_instance_valid(a) and a.name=="FullPowerActivity")
	assert(a.powered==active and a.visible==active and a.bank.emission_enabled==active)
	assert(a.rings.size()==2 and a.head.mesh!=null and a.bank!=a.cyan)
	var expected:float=fposmod(g.sim.elapsed_active_seconds()/a.PERIOD+float(posmod(c.x*37+c.y*73,97))/97.,1.)
	assert(is_equal_approx(a.phase,expected))
	assert(b.node.get_node("power_station/FullPowerActivity")==a)
	var model:MeshInstance3D=b.node.get_node("power_station")
	var bounds:AABB=model.mesh.get_aabb()
	for ring in a.rings+[a.head]:
		assert(bounds.has_point(ring.position))
		assert(ring.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for i in model.mesh.get_surface_count():
		var m:=model.mesh.surface_get_material(i) as StandardMaterial3D
		if m!=null and m.resource_name=="CrystalFeed":
			assert(model.get_surface_override_material(i)==a.bank and m!=a.bank and m.emission_enabled==active)
func ticks(seconds:float):
	for n in roundi(seconds*30.):g._process(1./30.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "battery-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m16" and g.sim.discharged_crystals==1 and not g.sim.structures[PLANT16].powered)
		verify(PLANT16,false)
		var stock:int=g.sim.crystals
		act("dig",PLANT16);g._process(0.);await process_frame
		assert(g.hud._energy_action.visible and not g.hud._energy_action.disabled)
		input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
		assert(not activity(PLANT16).visible)
		clock_until("real replacement fuel after cold Continue",func():return g.sim.structures[PLANT16].powered,20.)
		verify(PLANT16,true);assert(g.sim.crystals==stock-1 and g.sim.discharged_crystals==1)
		print("FULL_POWER_ACTIVITY_BATTERY_COLD_OK no illuminated empty bank; replacement fuel restarts")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and g.sim.structures[A].powered and g.sim.structures[B].powered)
		verify(A,true);verify(B,true)
		if "cadence" in args:
			var fps:int=int(args[-1])
			assert(fps in [5,10,30])
			if fps==10:
				for n in 3:g.hud.time_requested.emit("faster")
				assert(g.speed==2.)
			var start:int=g.sim.elapsed_ticks
			for i in (fps/2 if fps==10 else fps):g._process(1./float(fps))
			verify(A,true);verify(B,true)
			var enc:=HashingContext.new();enc.start(HashingContext.HASH_SHA256);enc.update(var_to_bytes([state(A),state(B)]))
			print("FULL_POWER_ACTIVITY_CADENCE ticks=",g.sim.elapsed_ticks-start," signature=",enc.finish().hex_encode())
			quit();return
		var prev:=state(B);var clock:int=g.sim.elapsed_ticks
		for n in 30:g._process(0.)
		assert(prev==state(B) and g.sim.elapsed_ticks==clock)
		assert(state(A)!=state(B) and activity(A).bank!=activity(B).bank)
		var a:=state(A);var b:=state(B)
		ticks(.6);assert(state(A)!=a and state(B)!=b)
		print("FULL_POWER_ACTIVITY_COLD_OK exact clock phase and separate banks")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(15 if "battery" in args else 23);g.set_process(false);g._process(0.)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	if "battery" in args:
		assert(g.current_id=="m16")
		for i in g.sim.workers.size():
			if g.sim.workers[i].cell in [Vector2i(3,9),Vector2i(2,9),Vector2i(1,8),PLANT16]:move_to(i,Vector2i(1,6))
		for c in [Vector2i(3,9),Vector2i(2,9)]:act("road",c);assert(g.sim.roads.has(c))
		await full_station(PLANT16,Vector2i.DOWN);verify(PLANT16,false)
		var stock:int=g.sim.crystals
		act("dig",PLANT16);g._process(0.);await process_frame
		assert(g.hud._energy_action.visible and not g.hud._energy_action.disabled)
		input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
		assert(not activity(PLANT16).visible and g.sim.workers.any(func(w):return w.state in ["battery_pickup","fuel_deliver"]))
		clock_until("charged crystal physically delivered",func():return g.sim.structures[PLANT16].powered,20.)
		verify(PLANT16,true);var first:=state(PLANT16);ticks(.5);assert(state(PLANT16)!=first)
		clock_until("real finite crystal depletes",func():return not g.sim.structures[PLANT16].powered,30.)
		verify(PLANT16,false)
		clock_until("depleted piece physically returned to store",func():return g.sim.discharged_crystals==1,20.)
		assert(g.sim.crystals==stock-1 and not g.sim.roads[Vector2i(2,9)])
		key(KEY_F5);assert(Save.read_slot().state.discharged_crystals==1)
		print("FULL_POWER_ACTIVITY_BATTERY_OK powered only during actual charge; spent crystal physically returned, stock=",stock,"->",g.sim.crystals)
		quit();return
	assert(g.current_id=="m24")
	for i in g.sim.workers.size():
		if g.sim.workers[i].cell in [A,ROAD_A,ROAD_B,B,Vector2i(1,7),Vector2i(4,10)]:move_to(i,Vector2i(1,6))
	act("road",ROAD_A);assert(g.sim.roads.has(ROAD_A))
	await full_station(A,Vector2i.DOWN)
	if "baseline" in args:
		assert(g.world.buildings[A].mechanism==null)
		print("FULL_POWER_BASELINE_STATIC actual constructed expanded station has no activity mechanism")
		quit();return
	verify(A,true)
	act("road",ROAD_B);assert(g.sim.roads.has(ROAD_B))
	await full_station(B,Vector2i.UP);verify(B,true)
	assert(activity(A).bank!=activity(B).bank and activity(A).cyan!=activity(B).cyan and activity(A).rings[0].mesh==activity(B).rings[0].mesh and activity(A).phase!=activity(B).phase)
	var olda:=state(A);var oldb:=state(B);var stable_id:int=activity(B).get_instance_id()
	ticks(.7);assert(olda!=state(A) and oldb!=state(B) and stable_id==activity(B).get_instance_id())
	var pause_a:=state(A);var pause_b:=state(B);var clock:int=g.sim.elapsed_ticks
	key(KEY_ESCAPE);g._process(0.);ticks(.7)
	assert(g.paused and g.sim.elapsed_ticks==clock and state(A)==pause_a and state(B)==pause_b)
	key(KEY_ESCAPE);g._process(0.)
	for n in 10:g._process(0.)
	assert(state(A)==pause_a and state(B)==pause_b)
	verify(A,true);verify(B,true)
	key(KEY_F5);assert(Save.read_slot().state.structures[A].full_power_facing==Vector2i.DOWN)
	print("FULL_POWER_ACTIVITY_DUAL_ACTUAL_OK both physical stations powered, separated phase/materials, no updates on pause; saved.")
	quit()

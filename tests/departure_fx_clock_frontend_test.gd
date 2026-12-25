extends "res://tests/t04_route_wheel_clock_frontend_test.gd"
var fx_name:String
func observe_effect(baseline:bool):
	var ring:=g.world.get_node_or_null(fx_name) as Node3D
	assert(ring!=null,"actual departure must create real visual")
	var phase_start:float=ring.position.y;var start_scale:Vector3=ring.scale;var tick:int=g.sim.elapsed_ticks
	while g.sim.elapsed_ticks<tick+6:g._process(1./30.)
	if baseline:
		assert(absf(ring.position.y-phase_start)<.00001)
		key(KEY_ESCAPE);g._process(0.);await create_timer(.15).timeout
		assert(is_instance_valid(ring) and ring.position.y>phase_start+.005)
		print("DEPARTURE_FX_OLD_CLOCK actual ",fx_name," 6 game ticks no motion; while game paused wall-time tween moved ",ring.position.y-phase_start)
		return
	assert(g.world._departure_shimmers.size()==2)
	var phase:=float(g.sim.elapsed_ticks-tick)*Sim.STEP/(.52*.8)
	var expected:=phase_start+.74*(.5-.5*cos(PI*phase))
	assert(absf(ring.position.y-expected)<.00001 and ring.scale.is_equal_approx(start_scale.lerp(Vector3(.24,1.,.24),phase)))
	key(KEY_ESCAPE);g._process(0.);var frozen:=ring.transform;var stop_tick:int=g.sim.elapsed_ticks
	await create_timer(.2).timeout;g._process(.5);assert(g.sim.elapsed_ticks==stop_tick and ring.transform==frozen)
	key(KEY_ESCAPE);g._process(0.)
	key(KEY_F5)
	print("DEPARTURE_FX_GAME_CLOCK_OK actual ",fx_name," 6 ticks phase=",phase," y=",expected," pause fixed and real save before expiry")
	while g.sim.elapsed_ticks<tick+13:g._process(1./30.)
	assert(g.world._departure_shimmers.is_empty() and not g.world.has_node(fx_name))
	print("DEPARTURE_FX_EXPIRED fixed 13 ticks, removed promptly")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.world._departure_shimmers.is_empty() and not g.world.has_node("MinerEvacuation") and not g.world.has_node("VehicleDeparture"))
		if g.current_id=="m05":assert(g.sim.workers[1].state=="evacuated" and g._unread_evacuations==0)
		else:assert(g.current_id=="t04" and truck_index()<0 and g.sim.piles[Vector2i(6,4)].return_crystal==2)
		print("DEPARTURE_FX_COLD_OK no old animation or event replay; actual evacuation/payment persisted ",g.current_id)
		quit();return
	if "vehicle" in args:
		await actual_scenario();fx_name="VehicleDeparture"
		for order in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:act(order[0],order[1])
		act("dig",Vector2i(2,1));await process_frame;input_click(g.hud._transport_action.get_global_rect().get_center())
		clock_until("actual driver trained",func():return g.sim.workers.any(func(w):return w.get("driver",false)),25.)
		act("vehicle_truck",Vector2i(1,1));clock_until("actual paid delivery",func():return truck_index()>=0 and g.sim.workers[truck_index()].state=="idle",40.)
		var i:=truck_index();key(KEY_1);g.world.vehicle_pressed.emit(i);g.world.ground_command.emit(Vector2i(6,4));assert(g.sim.workers[i].state=="direct_move")
		clock_until("real paid vehicle reaches voluntary return site",func():return g.sim.workers[i].cell==Vector2i(6,4) and g.sim.workers[i].state=="idle",45.)
		g.world.vehicle_pressed.emit(i);g._process(0.);assert(g.hud._return_action.visible and not g.hud._return_action.disabled,str(g.sim.message))
		var stock:int=g.sim.crystals;input_click(g.hud._return_action.get_global_rect().get_center());g._process(0.)
		assert(truck_index()<0 and g.sim.crystals==stock and g.sim.piles[Vector2i(6,4)].return_crystal==2)
	else:
		fx_name="MinerEvacuation"
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(4);g.set_process(false);g._process(0.)
		assert(g.current_id=="m05" and g.sim.workers[1].state!="evacuated")
		g.world.miner_pressed.emit(1);g._process(0.);await process_frame
		assert(g.hud._miner_evacuation.visible and not g.hud._miner_evacuation.disabled)
		input_click(g.hud._miner_evacuation.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible)
		var ok:Button=g._evacuation_dialog.get_ok_button()
		input_click(Vector2(g._evacuation_dialog.position)+ok.get_global_transform_with_canvas()*(ok.size/2.));await process_frame;g._process(0.)
		assert(g.sim.workers[1].state=="evacuated" and g._unread_evacuations==1)
	await observe_effect("baseline" in args)
	quit()

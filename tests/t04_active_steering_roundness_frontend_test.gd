extends "res://tests/t04_route_wheel_clock_frontend_test.gd"
func wheel_sample(rig:Node3D,index:int,steer:float)->Dictionary:
	var tire:Node3D=rig.find_child("Wheel%d"%index,true,false)
	var sleeve:Node3D=rig.find_child("RoundTire%d"%index,true,false)
	var basis:=tire.global_basis
	var axes:=[basis.x.normalized(),basis.y.normalized(),basis.z.normalized()]
	var dot:=maxf(absf(axes[0].dot(axes[1])),maxf(absf(axes[0].dot(axes[2])),absf(axes[1].dot(axes[2]))))
	var radial:=absf(basis.y.length()/basis.z.length()-1.)
	var hub:Vector3=rig.to_local(tire.global_position)
	assert(hub.distance_to(Vector3(-.334 if index%2==0 else .334,.155*1.053,.437 if index<2 else -.427))<.00002)
	var angle:=0. if index>=2 else steer*(1. if (index==0 and steer<0.) or (index==1 and steer>0.) else .82)
	var parent:Basis=sleeve.get_parent_node_3d().global_basis
	var want:Basis=parent.orthonormalized()*Basis(Vector3.UP,angle)
	var axis_error:=1.-absf(want.x.dot(axes[0]))
	return {"radial":radial,"skew":dot,"axis_error":axis_error,"lateral":basis.x.length(),"r_y":basis.y.length(),"r_z":basis.z.length()}
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args();var fps:=60
	for word in args:
		if word.is_valid_int():fps=int(word)
	await actual_scenario()
	for order in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:act(order[0],order[1])
	act("dig",Vector2i(2,1));await process_frame;input_click(g.hud._transport_action.get_global_rect().get_center())
	clock_until("actual driver trained",func():return g.sim.workers.any(func(w):return w.get("driver",false)),25.)
	act("vehicle_truck",Vector2i(1,1));clock_until("actual paid truck",func():return truck_index()>=0 and g.sim.workers[truck_index()].state=="idle",40.)
	var i:=truck_index();g._process(0.);var rig:Node3D=g.world.fleets[i];var w:Dictionary=g.sim.workers[i]
	key(KEY_1);g.world.vehicle_pressed.emit(i);g.world.ground_command.emit(Vector2i(6,4));assert(w.state=="direct_move")
	g._process(0.)
	if "baseline" not in args:assert(not rig.get_meta("truck_route_moving",false),"a queued order without actual travel cannot spool")
	var peak_radial:=0.;var peak_skew:=0.;var peak_axis:=0.;var peak_steer:=0.;var samples:=0;var paused_once:=false
	for n in 1800:
		g._process(1./float(fps));var steer:float=rig.get_meta("truck_steer",0.)
		peak_steer=maxf(peak_steer,absf(steer))
		if absf(steer)>.10:
			samples+=1
			for k in 4:
				var rec:=wheel_sample(rig,k,steer)
				peak_radial=maxf(peak_radial,rec.radial);peak_skew=maxf(peak_skew,rec.skew);peak_axis=maxf(peak_axis,rec.axis_error)
				if "baseline" not in args:
					assert(rec.radial<.00002 and rec.skew<.00002 and rec.axis_error<.00002,str(rec))
					assert(absf(rec.lateral-rig.scale.x*1.053)<.00002 and absf(rec.r_y-rig.scale.y*1.053)<.00002 and absf(rec.r_z-rig.scale.y*1.053)<.00002,str(rec))
			if not paused_once:
				var tire:Node3D=rig.find_child("Wheel0",true,false);var saved:=tire.global_basis;var tick:int=g.sim.elapsed_ticks
				key(KEY_ESCAPE);g._process(.5);assert(g.sim.elapsed_ticks==tick and tire.global_basis.is_equal_approx(saved));key(KEY_ESCAPE);g._process(0.);paused_once=true
		if w.state=="idle" and w.cell==Vector2i(6,4):break
	assert(w.state=="idle" and w.cell==Vector2i(6,4))
	if "baseline" in args and fps>=60:
		assert(peak_steer<.15,str([peak_steer,samples]))
		print("TRUCK_ACTIVE_STEER_BASELINE_HIGHFPS fps=",fps," real steer=",peak_steer," active samples=",samples," gaps between fixed simulation ticks cancel steering")
		quit();return
	assert(samples>=3 and paused_once and peak_steer>.15,str([peak_steer,samples,paused_once]))
	if "baseline" not in args:
		var rolled:=wheel_basis(i)
		for n in fps:g._process(1./float(fps))
		assert(not rig.get_meta("truck_route_moving",true) and absf(rig.get_meta("truck_steer",1.))<.00001 and wheel_basis(i).is_equal_approx(rolled))
	if "baseline" in args:
		assert(peak_radial>.005 and peak_skew>.02,str([peak_radial,peak_skew]))
		print("TRUCK_ACTIVE_STEER_BASELINE fps=",fps," real steer=",peak_steer," radial ratio error=",peak_radial," skew=",peak_skew," axle heading error=",peak_axis," samples=",samples)
	else:
		print("TRUCK_ACTIVE_STEER_OK fps=",fps," real steer=",peak_steer," max radial error=",peak_radial," max skew=",peak_skew," axle heading error=",peak_axis," samples=",samples," pause & paid route unchanged")
	quit()

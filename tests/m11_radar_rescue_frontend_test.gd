extends "res://tests/m11_two_docks_frontend_test.gd"
func show_radar():
	if not g.radar.visible:key(KEY_M)
	g._process(0.);assert(g.radar.visible)
func track(i:int):
	var r=g.radar;show_radar()
	var p:Vector2=r._map_point(g.sim.workers[i].pos)
	assert(r.MAP_AREA.has_point(p))
	input_click(r.panel.get_global_transform_with_canvas()*p)
	assert(r._worker_selected==i and not r._track_button.disabled)
	input_click(r._track_button.get_global_rect().get_center());g._process(0.)
	assert(r._tracking and r._map_point(g.sim.workers[i].pos).is_equal_approx(r.MAP_AREA.get_center()))
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var args:=OS.get_cmdline_user_args();var r=g.radar
	if "cargo" in args:
		assert(g.current_id=="m11")
		var sailor:int=g.sim.workers.find_custom(func(k):return k.vehicle=="cargo_carrier")
		assert(sailor>=0);var loaded:Dictionary=g.sim.workers[sailor]
		assert(loaded.has("carrier_passenger") and loaded.has("carrier_foot_passenger"))
		track(sailor);var both:=[loaded.carrier_passenger,loaded.carrier_foot_passenger]
		var hidden:=false
		for c in g.sim.cells:
			if not g.sim.revealed.has(c):
				var pt:Vector2=r._map_point(Vector2(c))
				if r.MAP_AREA.has_point(pt):
					assert(r._map_tooltip(pt).is_empty());hidden=true
		for n in 14:
			g._process(1./30.)
			assert(r._worker_position(sailor)==loaded.pos and r._tracking)
			for ix in both:assert(g.sim.workers[ix].state=="carrier_stowed" and not r._worker_position(ix).is_finite())
		# On a zoomed-in map there may be no fog inside the lens; always test
		# the actual fog rule again from the full surveyed overview.
		input_click(r._track_button.get_global_rect().get_center());g._process(0.)
		for c in g.sim.cells:
			if not g.sim.revealed.has(c) and r.MAP_AREA.has_point(r._map_point(Vector2(c))):
				assert(r._map_tooltip(r._map_point(Vector2(c))).is_empty());hidden=true;break
		assert(hidden)
		print("M11_RADAR_CARGO_ONLY real carrier tracked, truck+person hidden and unexplored tooltip empty");quit();return
	assert(g.current_id=="m11" and g.sim.structures[NEAR].powered and g.sim.structures[FAR].powered and g.sim.water_rescued==0)
	var i:int=g.sim.workers.find_custom(func(k):return k.vehicle=="rapid_rider" and k.ferry_home==FAR_WATER)
	var j:int=g.sim.workers.find_custom(func(k):return k.vehicle=="rapid_rider" and k.ferry_home==NEAR_WATER)
	assert(i>=0 and j>=0 and i!=j)
	var w:Dictionary=g.sim.workers[i];var crew:int=g.sim.active_worker_count()
	if "cold" not in args:
		assert(pick_rig(g.world.fleets[i],i))
		assert(w.state=="idle" and not w.ferry_passenger and g.hud._rapid_mode_button.text=="Автоспасение")
		var b:Button=g.hud._rapid_mode_button;input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.sim.rapid_rider_manual(i))
		clock_until("sailor actually heads to the island",func():return w.state=="ferry_pickup" and not w.ferry_passenger,15.)
		track(i)
		var pan:Vector3=g.world.pan;var stock:int=g.sim.crystals
		clock_until("real passenger picked up on return route",func():return w.state=="ferry_return" and w.ferry_passenger,30.)
		assert(g.sim.active_worker_count()==crew and g.sim.water_rescued==0 and g.sim.crystals==stock and g.world.pan.is_equal_approx(pan) and g.sim.workers[j].cell==NEAR_WATER)
		var point:Vector2=r._map_point(w.pos)
		print("M11_RADAR_PICKUP tracked=",r._tracking," radar_pos=",r._worker_position(i)," hull_pos=",w.pos," second=",r._worker_position(j)," roster=",crew)
		if "old" in args:
			assert(not r._tracking and r._worker_selected==-1 and not r._worker_position(i).is_finite() and r._worker_position(j).is_finite())
			print("M11_RADAR_OLD_RESCUE_DISAPPEARED");quit();return
		assert(r._tracking and r._worker_position(i)==w.pos and point.is_equal_approx(r.MAP_AREA.get_center()))
		assert(r._map_tooltip(point).contains("Rapid Rider") and r._map_tooltip(point).contains("пассажир"))
		assert(r._target_title().contains("пассажир") and r._hit_worker(point,r.layout.size.x/g.sim.width)==i)
		var pos:Vector2=w.pos;key(KEY_SPACE);for k in 24:g._process(1./30.)
		assert(r._tracking and w.pos==pos and g.sim.water_rescued==0);key(KEY_SPACE);key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.mission_id=="m11" and slot.state.workers[i].ferry_passenger and slot.state.workers[i].pos==pos)
		print("M11_RADAR_RESCUE_SAVED at=",pos," same camera, no rescue credited");quit();return
	assert(w.ferry_passenger and w.state=="ferry_return" and not r._tracking and r._worker_selected<0)
	track(i);assert(r._map_tooltip(r.MAP_AREA.get_center()).contains("пассажир"))
	var pan:Vector3=g.world.pan;var other:Vector2=g.sim.workers[j].pos;var frames_checked:=0
	var cargo:Dictionary=g.sim.workers[j]
	while w.ferry_passenger and frames_checked<900:
		g._process(1./30.);frames_checked+=1
		assert(r._tracking and r._worker_position(i)==w.pos and r._map_point(w.pos).is_equal_approx(r.MAP_AREA.get_center()))
		assert(g.world.pan.is_equal_approx(pan) and cargo.pos==other)
		if w.ferry_passenger:assert(g.sim.active_worker_count()==crew and g.sim.water_rescued==0)
	assert(frames_checked>0 and w.cell==FAR_WATER and w.state=="idle" and not w.ferry_passenger and g.sim.active_worker_count()==crew+1 and g.sim.water_rescued==1)
	assert(r._target_title()=="Rapid Rider" and r._worker_position(crew).is_finite() and g._unread_found==1 and not g.sim.finished)
	print("M11_RADAR_RESCUE_COLD_OK tracked ",frames_checked," frames to powered docks, survivor appears once on disembark, other sailor independent");quit()

extends "res://tests/m16_laser_recharge_frontend_test.gd"

func radar_pixel(r, p:Vector2)->Vector2:
	return r.panel.get_global_transform_with_canvas()*p

func pointer_for_seam(r, c:Vector2i)->Vector2:
	var unit:float=r.layout.size.x/float(g.sim.width)
	var center:Vector2=r._map_point(Vector2(c))
	for x in [0.,-.36,.36]:
		for y in [0.,-.36,.36]:
			var p:=center+Vector2(x,y)*unit
			if r.MAP_AREA.has_point(p) and r._map_tooltip(p).begins_with("Зарядная жила"):return p
	return Vector2.INF

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "baseline" in args or "fresh" in args:
		await launch_row(15,true);g.set_process(false)
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	g._process(0.)
	assert(g.current_id=="m16" and g.sim.battery_mode and g.sim.revealed.has(SEAM) and g.sim.cells[SEAM]=="floor" and g.sim.recharge_cells==[SEAM])
	assert(g.sim.geology_contacts().is_empty())
	key(KEY_M);g._process(0.);await process_frame
	var r=g.radar
	assert(r.visible)
	if "baseline" in args:
		var old:=pointer_for_seam(r,SEAM);assert(old.is_finite() and r._map_tooltip(old)=="Зарядная жила")
		var clicked:Array=[];r.focus_requested.connect(func(c):clicked.append(c))
		input_click(radar_pixel(r,old));g._process(0.)
		assert(clicked==[SEAM] and Vector2i(g.world._pick(Vector2(root.size)*.5))==SEAM)
		print("M16_KNOWN_RECHARGE_OLD_REAL known floor, no scanner contacts, ordinary seam tooltip and focus")
		quit();return
	assert(r.KNOWN_RECHARGE_INK.r>.8 and r.KNOWN_RECHARGE_INK.g>.65 and r.KNOWN_RECHARGE_INK.b<.5)
	var spent:int=g.sim.discharged_crystals
	var bank:int=g.sim.crystals
	var receipts:int=g.sim.delivered_crystals
	if "fresh" in args or "order" in args:
		assert(spent==(0 if "fresh" in args else 1))
		var fog=g.sim.revealed.duplicate()
		var old_jobs=g.sim.workers.duplicate(true)
		var queue=g.sim.queued.duplicate()
		var accepted:Array=[]
		r.focus_requested.connect(func(c):accepted.append(c))
		var hidden:Vector2i=g.sim.cells.keys().filter(func(c):return not g.sim.revealed.has(c))[0]
		var counted:=0
		for sz in [Vector2i(800,480),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=sz;await process_frame;await process_frame
			for density in ["auto","compact","large"]:
				r.set_ui_scale(density);await process_frame
				while r._zoom_step>0:
					input_click(r._minus_button.get_global_rect().get_center());g._process(0.)
				for zoom in range(4):
					var unit:float=r.layout.size.x/float(g.sim.width)
					var exact:=Rect2(r.layout.position+Vector2(SEAM)*unit,Vector2.ONE*unit).intersection(r.MAP_AREA)
					var box:Rect2=r._known_recharge_box(SEAM)
					assert(box.is_equal_approx(exact) and not r._known_recharge_box(hidden).has_area() and not r._known_recharge_box(Vector2i(-1,-1)).has_area())
					assert(not r._known_recharge_box(g.sim.base).has_area())
					if box.has_area():
						assert(r.MAP_AREA.encloses(box))
						counted+=1
					if zoom<3:
						input_click(r._plus_button.get_global_rect().get_center());g._process(0.)
				while r._zoom_step>0:
					input_click(r._minus_button.get_global_rect().get_center());g._process(0.)
				var p:=pointer_for_seam(r,SEAM);assert(p.is_finite())
				assert(r._map_tooltip(p).ends_with("на складе разряженных: %d"%spent))
				input_click(radar_pixel(r,p));g._process(0.)
				assert(accepted.back()==SEAM and Vector2i(g.world._pick(Vector2(root.size)*.5))==SEAM)
				assert(g.sim.revealed==fog and g.sim.queued==queue and g.sim.crystals==bank and g.sim.discharged_crystals==spent and g.sim.workers==old_jobs)
		# Normal radar tracking follows a real visible building; a clipped seam
		# never paints beyond the map area and is not the tracked entity.
		var pointer:Vector2=r._map_point(Vector2(g.sim.base))
		input_click(radar_pixel(r,pointer));g._process(0.)
		assert(not r._track_button.disabled)
		input_click(r._track_button.get_global_rect().get_center());g._process(0.)
		assert(r._tracking and r.MAP_AREA.encloses(r._known_recharge_box(SEAM)))
		input_click(r._track_button.get_global_rect().get_center());g._process(0.)
		assert(not r._tracking)
		key(KEY_M);g._process(0.)
		assert(not r.visible and not r._known_recharge_box(SEAM).has_area())
		print("M16_KNOWN_RECHARGE_LAYOUT_OK cases=36 visible=",counted," focus clicks=",accepted.size()," no orders or scanner contacts")
		if "fresh" in args:quit();return
		root.size=Vector2i(1280,720);await process_frame;await process_frame
		key(KEY_M);g._process(0.)
		input_click(radar_pixel(r,pointer_for_seam(r,SEAM)));g._process(0.)
		key(KEY_M);g._process(0.)
		key(KEY_1)
		var at:=screen_cell(SEAM)
		for j in 12:
			if at.is_finite() and not g.hud.blocks_crew_pointer(at):break
			key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(SEAM)
		assert(at.is_finite() and not g.hud.blocks_crew_pointer(at))
		input_click(at);g._process(0.);await process_frame
		assert(g._energy_context()=="seam" and g.hud._energy_action.visible and not g.hud._energy_action.disabled)
		input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
		assert(g.sim.discharged_crystals==spent-1 and g.sim.crystals==bank and g.sim.delivered_crystals==receipts)
		key(KEY_M);g._process(0.)
		assert(r._known_recharge_box(SEAM).has_area() and "шахтёр идёт за разряженным кристаллом" in r._known_recharge_hint(SEAM))
		clock_until("worker physically carries depleted crystal",func():return g.sim.workers.any(func(w):return w.target==SEAM and w.state=="recharge_deliver" and w.cargo=="discharged"),20.)
		assert("кристалл несут к жиле" in r._known_recharge_hint(SEAM))
		key(KEY_F5)
		print("M16_KNOWN_RECHARGE_OUTWARD_F5 stock=",bank," receipts=",receipts)
	elif "charge" in args:
		var worker:int=g.sim.workers.find_custom(func(w):return w.target==SEAM and w.state=="recharge_deliver" and w.cargo=="discharged")
		assert(worker>=0 and r._known_recharge_hint(SEAM).contains("кристалл несут к жиле"))
		clock_until("worker charges at known seam",func():return g.sim.workers[worker].state=="recharging",20.)
		assert(g.sim.workers[worker].cell.distance_squared_to(SEAM)<=1 and r._known_recharge_hint(SEAM).contains("идёт зарядка"))
		assert(g.sim.crystals==bank and g.sim.delivered_crystals==receipts)
		key(KEY_F5)
		print("M16_KNOWN_RECHARGE_CHARGING_F5 stock=",bank," receipts=",receipts)
	elif "return" in args:
		var worker:int=g.sim.workers.find_custom(func(w):return w.target==SEAM and w.state=="recharging" and w.cargo=="discharged")
		assert(worker>=0 and r._known_recharge_hint(SEAM).contains("идёт зарядка"))
		clock_until("worker carries physically charged crystal",func():return g.sim.workers[worker].state=="recharge_return" and g.sim.workers[worker].cargo=="crystal",20.)
		assert(r._known_recharge_hint(SEAM).contains("заряженный кристалл несут на склад") and g.sim.crystals==bank and g.sim.delivered_crystals==receipts)
		key(KEY_F5)
		print("M16_KNOWN_RECHARGE_RETURN_F5 stock=",bank," receipts=",receipts)
	elif "finish" in args:
		var worker:int=g.sim.workers.find_custom(func(w):return w.target==SEAM and w.state=="recharge_return" and w.cargo=="crystal")
		assert(worker>=0 and r._known_recharge_hint(SEAM).contains("заряженный кристалл несут на склад"))
		clock_until("one actual recharge delivered",func():return g.sim.workers[worker].state=="idle" and g.sim.workers[worker].cargo.is_empty(),30.)
		assert(g.sim.crystals==bank+1 and g.sim.delivered_crystals==receipts and g.sim.discharged_crystals==0 and r._known_recharge_hint(SEAM).ends_with("на складе разряженных: 0"))
		print("M16_KNOWN_RECHARGE_REAL_OK stock=",bank,"->",g.sim.crystals," mined receipts unchanged=",receipts)
	g.queue_free();await process_frame;await process_frame;quit()

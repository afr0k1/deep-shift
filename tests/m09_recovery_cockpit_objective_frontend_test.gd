extends "res://tests/m09_ice_digger_partner_frontend_test.gd"

func gameplay_state()->Array:
	var s=g.sim
	return [s.workers.duplicate(true),s.revealed.duplicate(),s.queued.duplicate(),s.structures.duplicate(true),s.crystals,s.ore,s.delivered_crystals,s.elapsed_ticks,s.recovered_vehicle,s.message]

func camera_pose()->Array:
	return [g.world.center,g.world.pan,g.world.orbit,g.world.zoom,g.world.view_mode]

func camera_cell()->Vector2i:
	var p:Vector3=g.world.center+g.world.pan
	return Vector2i(roundi(p.x),roundi(p.z))

func layouts(expect:String,goal_available:bool):
	var hud=g.hud
	var before:=gameplay_state()
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size;await process_frame
		for style in ["auto","compact","large"]:
			hud.set_ui_scale(style);g.radar.set_ui_scale(style);g._process(0.);await process_frame
			var label:Label=hud._objective;var button:Button=hud._goal_focus
			assert(label.text==expect and label.tooltip_text==expect and label.get_line_count()<=2 and label.get_visible_line_count()==label.get_line_count(),str([size,style,label.text,label.size,label.get_line_count(),label.get_visible_line_count()]))
			assert(root.get_visible_rect().grow(.7).encloses(label.get_global_rect()))
			assert(button.visible==goal_available)
			if goal_available:
				assert(root.get_visible_rect().grow(.7).encloses(button.get_global_rect()) and not button.get_global_rect().intersects(label.get_global_rect()))
	root.size=Vector2i(1280,720);hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	assert(gameplay_state()==before)
	print("M09_RECOVERY_ACTOR_LAYOUTS_OK 18 real layouts text=",expect)

func radar_home():
	key(KEY_M);g._process(0.)
	var r=g.radar
	assert(r.visible)
	input_click(r.panel.get_global_transform_with_canvas()*r._map_point(Vector2(g.sim.base)));g._process(0.)
	key(KEY_M);g._process(0.)
	assert(camera_cell()==g.sim.base)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim;var d:=ix("small_digger");var t:=ix("small_truck")
	assert(g.current_id=="m09" and d>=0 and t>=0 and d!=t and s.workers[d].vehicle_paid_crystals==1 and s.workers[t].vehicle_paid_crystals==2 and not s.failed and not s.finished)
	if "before" in a:
		assert(s.workers[d].state=="digging" and s.workers[d].target==PASS and not s.revealed.has(s.recover_cell) and g.hud._objective.text=="Найдите транспорт.")
		clock_until("actual Digger opens pass and receives automatic recovery",func():return s.revealed.has(s.recover_cell) and s.workers[d].state=="recovering" and not s.workers[d].path.is_empty() and s.workers[d].path.back()==s.recover_cell,30.)
		assert(g.hud._objective.text=="Шахтёр идёт к транспорту." and not s.finished,g.hud._objective.text)
		key(KEY_F5);assert(Save.read_slot().state.workers[d].state=="recovering")
		print("M09_RECOVERY_OLD_WRONG_ACTOR_F5 actual=",s.workers[d].vehicle," worker=",d," HUD=",g.hud._objective.text)
		clock_until("actual same Digger reaches transport",func():return s.finished and s.recovered_vehicle,30.)
		g._process(0.)
		assert(s.workers[d].cell==s.recover_cell and g.hud._objective.text=="Шахтёры дошли до транспорта.",g.hud._objective.text)
		print("M09_RECOVERY_OLD_WRONG_ARRIVAL actual=",s.workers[d].vehicle," HUD=",g.hud._objective.text)
		quit();return
	var running:="Small Digger едет к транспорту."
	var arrived:="Small Digger прибыл к транспорту."
	if "positive" in a:
		assert(s.workers[d].state=="digging" and s.workers[d].target==PASS and not s.revealed.has(s.recover_cell) and g.hud._objective.text=="Найдите транспорт.")
		var hidden_before:=gameplay_state();var pose:=camera_pose()
		assert(g._visible_field_goal()==s.NONE and not g.hud._goal_focus.visible)
		key(KEY_F9);g._process(0.)
		assert(gameplay_state()==hidden_before and camera_pose()==pose)
		clock_until("actual Digger opens gate and receives independent recovery",func():return s.revealed.has(s.recover_cell) and s.workers[d].state=="recovering" and not s.workers[d].path.is_empty() and s.workers[d].path.back()==s.recover_cell,30.)
		assert(g.hud._objective.text==running and g._recovery_objective_hint()==running and not s.finished,g.hud._objective.text)
		assert(g._visible_field_goal()==s.recover_cell and g.hud._goal_focus.visible)
		var before:=gameplay_state()
		await radar_home()
		key(KEY_F9);g._process(0.)
		assert(camera_cell()==s.recover_cell and gameplay_state()==before and s.workers[d].state=="recovering")
		await radar_home()
		input_click(g.hud._goal_focus.get_global_rect().get_center());g._process(0.);await process_frame
		assert(camera_cell()==s.recover_cell and gameplay_state()==before and s.workers[d].state=="recovering")
		await layouts(running,true)
		var pos:Vector2=s.workers[d].pos
		clock_until("automatic Digger moves along true route before F5",func():return s.workers[d].state=="recovering" and s.workers[d].pos.distance_squared_to(pos)>.03,5.)
		assert(s.workers[d].path.back()==s.recover_cell and g.hud._objective.text==running)
		key(KEY_F5);assert(Save.read_slot().state.workers[d]==s.workers[d])
		print("M09_RECOVERY_ACTOR_REAL_COLD_F5 worker=",d," pos=",s.workers[d].pos," destination=",s.recover_cell," HUD=",g.hud._objective.text)
	elif "cold" in a:
		assert(s.workers[d].state=="recovering" and not s.workers[d].path.is_empty() and s.workers[d].path.back()==s.recover_cell and g.hud._objective.text==running,g.hud._objective.text)
		var old:=gameplay_state()
		key(KEY_F9);g._process(0.)
		assert(camera_cell()==s.recover_cell and gameplay_state()==old)
		clock_until("same saved Digger actually reaches Tunnel Transport",func():return s.finished and s.recovered_vehicle,30.)
		assert(s.workers[d].cell==s.recover_cell and s.workers[d].vehicle=="small_digger" and s.workers[t].vehicle=="small_truck" and g.hud._objective.text==arrived and s.delivered_crystals==4 and s.crystals==0 and s.ore==1 and not s.failed,g.hud._objective.text)
		await layouts(arrived,false)
		print("M09_RECOVERY_ACTOR_REAL_ARRIVAL_OK actual=",s.workers[d].vehicle," HUD=",g.hud._objective.text," t=",s.elapsed_ticks)
	else:assert(false,"required mode")
	g.queue_free();await process_frame;await process_frame;quit()

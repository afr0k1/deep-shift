extends "res://tests/home_cycle_frontend_test.gd"
## Known different building type and independent camera/radar modes in real M04.
func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds171-home-modes"))
	var cfg:=ConfigFile.new()
	assert(not FileAccess.file_exists("user://campaign.cfg"))
	cfg.set_value("campaign","completed",["m01","m02","m03"])
	assert(cfg.save("user://campaign.cfg")==OK)
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	await launch_row(3,true);g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m04" and s.base==Vector2i(2,3))
	await cycle(building(s.base))
	var generator:=Vector2i(1,3)
	cell(generator,KEY_3)
	assert(s.construction_sites.has(generator) and not s.structures.has(generator))
	assert(g._home_cycle_targets()==[building(s.base)])
	clock_until("actual powered generator",func():return s.structures.get(generator,{}).get("powered",false),60.)
	assert(g._home_cycle_targets()==[building(s.base),building(generator)])
	await cycle(building(s.base))
	await cycle(building(generator),true)
	# Actual wheel motion out and back must reset even if net zoom is restored.
	var lens:float=g.world.zoom
	var p:=Vector2(640,300)
	for code in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var ev:=InputEventMouseButton.new();ev.position=p;ev.global_position=p;ev.button_index=code;ev.pressed=true;root.push_input(ev,true)
	assert(is_equal_approx(g.world.zoom,lens))
	await cycle(building(s.base))
	# Radar tracking is independently centered on the chosen visible object.
	key(KEY_M);g._process(0.);await process_frame
	var r=g.radar
	assert(r.visible)
	var radar_pixel:Vector2=r.panel.get_global_transform_with_canvas()*r._map_point(s.workers[0].pos)
	input_click(radar_pixel);g._process(0.);await process_frame
	assert(r._worker_selected>=0 and not r._track_button.disabled)
	var tracked:int=r._worker_selected
	input_click(r._track_button.get_global_rect().get_center());g._process(0.);await process_frame
	assert(r._tracking)
	await cycle(building(s.base))
	assert(r._tracking and r._worker_selected==tracked and r._map_point(s.workers[tracked].pos).is_equal_approx(r.MAP_AREA.get_center()))
	key(KEY_F2);g._process(0.);assert(g.world.view_mode=="shoulder")
	await cycle(building(s.base))
	assert(g.world.view_mode=="top" and r._tracking and r._worker_selected==tracked)
	print("HOME_DIFFERENT_BUILDING_RADAR_FOLLOW_OK")
	quit()

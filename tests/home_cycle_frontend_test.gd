extends "res://tests/erode_primary_relocation_frontend_test.gd"
# Two native campaigns in fresh disposable profiles. All gameplay changes
# use ordinary UI, keyboard and camera; only the M10 unlock list is seeded.
func camera_cell()->Vector2i:
	var p:Vector3=g.world.center+g.world.pan
	return Vector2i(roundi(p.x),roundi(p.z))

func cycle(expected:Dictionary,mouse:bool=false):
	var before:Dictionary=Save.capture(g.current_id,g.sim)
	var selected:Array=[g._selected_miner,g._selected_vehicle,g._selected_structure,g._selected_parked]
	if mouse:
		var button:Button=g.hud._home_cycle_button
		assert(button.is_visible_in_tree() and not button.disabled)
		input_click(button.get_global_rect().get_center())
	else:key(KEY_HOME)
	g._process(0.);await process_frame
	assert(g._home_cycle_target==expected,str([g._home_cycle_target,expected]))
	var cell_at:Vector2i=expected.cell if expected.kind=="building" else g.sim.workers[expected.index].cell
	assert(camera_cell()==cell_at and g.world.view_mode=="top",str([camera_cell(),cell_at,g.world.view_mode]))
	assert(Save.capture(g.current_id,g.sim)==before,"camera operation changed simulation")
	assert([g._selected_miner,g._selected_vehicle,g._selected_structure,g._selected_parked]==selected,"camera cycle changes selection")
	print("HOME_REAL_FOCUS ",expected," camera ",camera_cell())

func known_buildings()->Array:
	return g._home_cycle_targets().filter(func(t):return t.kind=="building")

func crew(index:int)->Dictionary:return {"kind":"crew","index":index}
func building(c:Vector2i)->Dictionary:return {"kind":"building","cell":c}

func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds171-home"),"Isolated QA profile required")
	var phase:=OS.get_cmdline_user_args()[0]
	if phase=="m10_fresh":
		var cfg:=ConfigFile.new()
		cfg.set_value("campaign","completed",range(1,10).map(func(i):return "m%02d"%i))
		assert(cfg.save("user://campaign.cfg")==OK)
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	if phase=="m01_fresh":
		await launch_row(0,true);g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m01" and s.fog_enabled and not s.revealed.has(s.base))
		assert(s.workers.size()==3 and g._home_cycle_targets()==[crew(0),crew(1),crew(2)])
		assert(g._home_cycle_target.is_empty())
		await cycle(crew(0));await cycle(crew(1),true);await cycle(crew(2));await cycle(crew(0))
		# Move the viewpoint manually; a new cycle starts at the first worker.
		key(KEY_Q);g._process(0.);await process_frame
		await cycle(crew(0))
		await cycle(crew(1))
		key(KEY_SPACE);assert(g.paused)
		await cycle(crew(2),true);key(KEY_SPACE);assert(not g.paused)
		# Follow and goal commands remain independent and reset the cycle.
		key(KEY_TAB);g._process(0.);await cycle(crew(0))
		key(KEY_F9);g._process(0.);assert(g._home_cycle_target==crew(0)) # No revealed F9 objective here.
		await cycle(crew(1))
		key(KEY_F5);assert(Save.read_slot().mission_id=="m01")
		assert(not s.revealed.has(s.base))
		print("HOME_M01_HIDDEN_NATIVE_OK");quit();return
	if phase=="m01_cold":
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m01" and not s.revealed.has(s.base) and g._home_cycle_target.is_empty())
		await cycle(crew(0))
		# Genuine opening wall gives access to the primary Tool Store.
		g.world.focus_cell(Vector2i(4,4),8.,-.7);g.world.render(s,0.)
		cell(Vector2i(4,4),KEY_1)
		clock_until("real base revealed",func():return s.revealed.has(s.base),120.)
		assert(s.revealed.has(s.base) and s.structures[s.base].kind=="tool_store")
		assert(known_buildings()==[building(s.base)])
		await cycle(building(s.base),true)
		print("HOME_M01_COLD_REVEAL_NATIVE_OK");quit();return
	if phase=="m10_fresh":
		await launch_row(9,true);g.set_process(false);g._process(0.)
		var s=g.sim;assert(g.current_id=="m10" and s.base==ORIGINAL)
		assert(not s.revealed.has(s.hq_cell))
		await cycle(building(ORIGINAL))
		click_tile(Vector2i(4,9),KEY_2);assert(s.ore==0 and s.roads.has(Vector2i(4,9)))
		for c in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5)]:
			g.world.focus_cell(c,8.,-.7);g.world.render(s,0.)
			click_tile(c,KEY_1);ready("real northern passage "+str(c),func():return s.cells[c] in ["floor","rubble"])
		ready("crew free",func():return s.workers.all(func(w):return w.state=="idle"))
		await press_store();view_tile(FIELD)
		assert(s.construction_sites.has(FIELD) and not s.structures.has(FIELD))
		assert(known_buildings()==[building(ORIGINAL)],"unfinished footprint must not be a target")
		await cycle(building(ORIGINAL))
		ready("physical new store assembled",func():return s.structures.has(FIELD))
		assert(known_buildings()==[building(ORIGINAL),building(FIELD)])
		await cycle(building(ORIGINAL));await cycle(building(FIELD),true);await cycle(building(ORIGINAL))
		ready("crew free before moving primary",func():return s.workers.all(func(w):return w.state=="idle"))
		await inspect_store(FIELD);assert(g.hud._return_action.visible and not g.hud._return_action.disabled,s.primary_relocation_error(FIELD))
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		assert(g._evacuation_dialog.visible);await dialog_button(g._evacuation_dialog.get_ok_button())
		assert(s.base==FIELD and not s.structures.has(ORIGINAL) and not s.revealed.has(s.hq_cell))
		assert(known_buildings()==[building(FIELD)])
		await cycle(building(FIELD));await cycle(building(FIELD),true)
		key(KEY_F5);assert(Save.read_slot().state.base==FIELD)
		print("HOME_M10_RELOCATION_NATIVE_OK");quit();return
	assert(phase=="m10_cold")
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m10" and s.base==FIELD and not s.structures.has(ORIGINAL))
	assert(g._home_cycle_target.is_empty() and known_buildings()==[building(FIELD)])
	await cycle(building(FIELD),true);await cycle(building(FIELD))
	print("HOME_M10_COLD_NATIVE_OK");quit()

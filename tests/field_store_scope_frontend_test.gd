extends "res://tests/erode_field_store_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "old" in a:
		var old:=Save.read_slot();assert(old.mission_id=="m10" and not old.state.allowed_modes.has("tool_store"))
		input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
		assert(g.current_id=="m10" and not g.sim.field_stores_enabled() and not g.hud._mode_selectable("tool_store") and g.sim.structures.values().all(func(v):return not v.has("field_store_front")))
		var old_stock:=[g.sim.ore,g.sim.crystals];g.sim.action_at(Vector2i(3,7),"tool_store");assert(g.sim.construction_sites.is_empty() and old_stock==[g.sim.ore,g.sim.crystals])
		key(KEY_F5);assert(not Save.read_slot().state.allowed_modes.has("tool_store"));print("FIELD_STORE_HISTORIC_M10_OK checkpoint from older game; no extra depot or new missions granted");quit();return
	await launch_row(9,true);g.set_process(false);g._process(0.);var s=g.sim
	var water:Vector2i=s.revealed.keys().filter(func(c):return s.cells[c]=="lava")[0];var standing:Vector2i=s.workers[0].cell;var dark:=Vector2i(25,14)
	var state:=[s.ore,s.crystals,s.structures.duplicate(true),s.revealed.duplicate()]
	for p in [water,standing,s.base,dark]:
		var preview:Dictionary=s.single_cell_placement_preview(p,"tool_store");assert(preview.is_empty() if p==dark else preview.get("role")=="invalid")
		s.action_at(p,"tool_store");assert(s.construction_sites.is_empty() and not s.recovered_hq)
	assert(state==[s.ore,s.crystals,s.structures,s.revealed])
	await launch_other();print("FIELD_STORE_NEGATIVE_SCOPE_OK hidden HQ, lava, occupied raider, original depot, unrelated mission rejected");quit()
func launch_other():
	g.hud.menu_requested.emit();await process_frame;await launch_row(4,true);g.set_process(false);g._process(0.)
	assert(g.current_id=="m05" and not g.hud._mode_selectable("tool_store") and not g.sim.field_stores_enabled())

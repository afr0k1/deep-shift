extends "res://tests/support/screen_player.gd"
# All regular icons and the independent-route submenu must remain clickable at
# ordinary compact resolutions. This also verifies legacy hotkey routing.
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(20);g.set_process(false)
	assert(g.current_id=="m21" and g.sim.vehicle_parking)
	for dims in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=dims;await process_frame;await process_frame
		for mode in ["compact","auto","large"]:
			g.hud.set_ui_scale(mode);key(KEY_1)
			input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
			assert(g.hud._tool_page=="vehicles")
			if not check_panel(dims,mode):return
			for id in ["vehicle_empty_scout","vehicle_empty_digger","vehicle_empty_truck","vehicle_empty_tunnel","vehicle_empty_rider","vehicle_empty_small_cutter"]:
				assert(g.hud._tools[id][0].is_visible_in_tree() and not g.hud._tools[id][0].disabled)
			assert(not g.hud._tools["vehicle"][0].visible and not g.hud._tools["vehicle_grinder"][0].visible)
			input_click(g.hud._page_buttons.vehicles_heavy.get_global_rect().get_center());await process_frame
			assert(g.hud._tool_page=="vehicles_heavy")
			if not check_panel(dims,mode):return
			assert(g.hud._tools["vehicle_empty_large_cutter"][0].visible and not g.hud._tools["vehicle_large_laser_cutter"][0].visible and g.hud._tools["vehicle_empty_chrome"][0].visible and not g.hud._tools["vehicle_chrome_crusher"][0].visible and g.hud._tools["vehicle_empty_grinder"][0].visible and g.hud._tools["vehicle_empty_dozer"][0].visible and g.hud._tools["vehicle_empty_carrier"][0].visible and not g.hud._tools["vehicle_cargo_carrier"][0].visible and not g.hud._tools["vehicle_loader_dozer"][0].visible and not g.hud._tools["vehicle_grinder"][0].visible)
			input_click(g.hud._tools["vehicle_empty_grinder"][0].get_global_rect().get_center());await process_frame
			assert(g.mode=="vehicle_empty_grinder")
			input_click(g.hud._tools["vehicle_empty_carrier"][0].get_global_rect().get_center());await process_frame
			assert(g.mode=="vehicle_empty_carrier")
			input_click(g.hud._tools["vehicle_empty_chrome"][0].get_global_rect().get_center());await process_frame
			assert(g.mode=="vehicle_empty_chrome")
			input_click(g.hud._tools["vehicle_empty_large_cutter"][0].get_global_rect().get_center());await process_frame
			assert(g.mode=="vehicle_empty_large_cutter")
			input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
			assert(g.hud._tool_page=="vehicles")
			input_click(g.hud._page_buttons.vehicles_quick.get_global_rect().get_center());await process_frame
			assert(g.hud._tool_page=="vehicles_quick")
			if not check_panel(dims,mode):return
			var columns:Dictionary={}
			for entry in g.hud._tools.values():
				if entry[0].visible:columns[entry[0].position.x]=true
			if dims==Vector2i(800,480) and mode=="large":assert(columns.size()==2 and g.hud._rail.size.x==140.)
			elif dims==Vector2i(1920,1080):assert(columns.size()==1 and g.hud._rail.size.x==78.)
			for id in ["vehicle","vehicle_truck","vehicle_scout","vehicle_tunnel_scout","vehicle_loader_dozer","vehicle_grinder","vehicle_rider","vehicle_cargo_carrier","vehicle_chrome_crusher","vehicle_large_laser_cutter","vehicle_small_laser_cutter"]:
				assert(g.hud._tools[id][0].is_visible_in_tree() and not g.hud._tools[id][0].disabled)
			assert(not g.hud._tools["vehicle_empty_tunnel"][0].visible)
			input_click(g.hud._tools["vehicle_tunnel_scout"][0].get_global_rect().get_center());await process_frame
			assert(g.mode=="vehicle_tunnel_scout")
			input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
			assert(g.hud._tool_page=="vehicles")
			input_click(g.hud._tools["vehicle_empty_tunnel"][0].get_global_rect().get_center());await process_frame
			assert(g.mode=="vehicle_empty_tunnel")
			key(KEY_6)
			assert(g.mode=="vehicle" and g.hud._tool_page=="vehicles_quick")
			key(KEY_T)
			assert(g.mode=="vehicle_truck" and g.hud._tool_page=="vehicles_quick")
			key(KEY_8)
			assert(g.mode=="vehicle_grinder" and g.hud._tool_page=="vehicles_quick")
			key(KEY_V)
			assert(g.mode=="vehicle_rider" and g.hud._tool_page=="vehicles_quick")
	print("INDEPENDENT_VEHICLE_MENU_LAYOUT_OK: 4 live sizes, 3 densities, all three pages and real heavy/quick/independent click/hotkey routing")
	g.queue_free();await process_frame;await process_frame;quit()
func check_panel(dims:Vector2i,mode:String)->bool:
	var rail:Rect2=g.hud._rail.get_global_rect();var steer:Rect2=g.hud._steering.get_global_rect()
	if rail.intersects(steer) or not root.get_visible_rect().grow(.3).encloses(rail):
		push_error("layout "+str(dims)+" "+mode+" "+str(g.hud._tool_page));quit(1);return false
	var rects:Array=[]
	for entry in g.hud._tools.values():
		if entry[0].visible:rects.append(entry[0].get_global_rect())
	for nav in g.hud._page_buttons.values():
		if nav.visible:rects.append(nav.get_global_rect())
	for i in rects.size():
		if not rail.grow(.4).encloses(rects[i]):
			push_error("button outside rail "+str(rects[i]));quit(1);return false
		for j in range(i+1,rects.size()):
			if rects[i].intersects(rects[j]):
				push_error("buttons intersect "+str(rects[i])+" "+str(rects[j]));quit(1);return false
	print("DENSITY_OK ",dims," ",mode," ",g.hud._tool_page," buttons=",rects.size(), " rail=",rail)
	return true

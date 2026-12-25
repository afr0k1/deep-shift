extends "res://tests/field_power_readout_test.gd"
const Save=preload("res://game/mission_save.gd")
const FULL_ROAD:=Vector2i(2,8)
func selected_road(c:Vector2i):
	g.world.focus_cell(c,8.0);g.world.render(g.sim,0.)
	cell(c,KEY_1);g._process(0.);await process_frame
	assert(g._selected_structure==c and g.hud._road_reclaim_button.visible)
func road_layouts():
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["auto","compact","large"]:
			g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
			var h=g.hud;var r:Rect2=h._road_reclaim_button.get_global_rect()
			assert(h._road_reclaim_button.visible and not h._road_reclaim_button.disabled)
			assert(h._inspection.get_global_rect().encloses(r) and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(r))
			for child in h._inspection.get_children():
				if child is Button and child!=h._road_reclaim_button and child.is_visible_in_tree():assert(not child.get_global_rect().intersects(r))
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
	print("FIELD_ROAD_LAYOUT_OK 12 actual selected road layouts")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "read" in args or "protected" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		if "protected" in args:
			assert(g.current_id=="m24" and g.sim.structures[Vector2i(2,7)].full_power_facing==Vector2i.DOWN)
			await selected_road(FULL_ROAD)
			assert(g.sim.roads[FULL_ROAD] and g.hud._road_reclaim_button.disabled and not g.sim.can_remove_field_road(FULL_ROAD))
			var before:Array=[g.sim.ore,g.sim.crystals,g.sim.roads.duplicate(),g.sim.elapsed_ticks]
			g.hud.road_reclaim_requested.emit()
			assert(before==[g.sim.ore,g.sim.crystals,g.sim.roads,g.sim.elapsed_ticks])
			print("FIELD_ROAD_PROTECTED_ACTUAL mandatory approach remains intact even direct button signal")
			quit();return
		assert(g.current_id=="m21" and not g.sim.roads.has(GAP) and g.sim.cells[GAP]=="rubble" and g.sim.rubble_depth[GAP]==1 and not g.sim.structures[AIR].powered and g.sim.oxygen_rate()<0)
		var stock:int=g.sim.ore
		g.world.focus_cell(GAP,8.0);g.world.render(g.sim,0.);cell(GAP,KEY_1)
		clock_until("real shovel clears removed path",func():return g.sim.cells[GAP]=="floor",25.)
		assert(not g.sim.structures[AIR].powered and not g.sim.roads.has(GAP) and g.sim.ore==stock)
		cell(GAP,KEY_2);key(KEY_1);g._process(0.)
		assert(g.sim.roads[GAP] and g.sim.structures[AIR].powered and g.sim.oxygen_rate()>0 and g.sim.ore==stock-1)
		print("FIELD_ROAD_REMOVAL_COLD_OK real shovel clears only, newly paid road restores network and oxygen: ore ",stock,"->",g.sim.ore)
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(20);g.set_process(false);g._process(0.)
	key(KEY_F9);g._process(0.);assert(g.current_id=="m21" and not g.sim.structures[AIR].powered)
	cell(GAP,KEY_1);clock_until("actual two-layer gap cleared",func():return g.sim.cells[GAP]=="floor",25.)
	cell(GAP,KEY_2);key(KEY_1);g._process(0.)
	assert(g.sim.roads[GAP] and g.sim.structures[AIR].powered and g.sim.oxygen_rate()>0)
	if "baseline" in args:
		g.world.focus_cell(GAP,8.0);g.world.render(g.sim,0.);cell(GAP,KEY_1);g._process(0.);await process_frame
		assert(not g.hud._road_reclaim_button.visible)
		print("FIELD_ROAD_BASELINE_MISSING real powered road no removal action")
		quit();return
	await selected_road(GAP);assert(not g.hud._road_reclaim_button.disabled and g.hud._road_reclaim_button.text.contains("щебень"))
	assert(g.world._structure_selector.visible and g.world._structure_selector.position.x==GAP.x and g.world._structure_selector.position.z==GAP.y)
	await road_layouts()
	var before:Array=[g.sim.ore,g.sim.crystals,g.sim.revealed.duplicate(),g.sim.elapsed_ticks]
	key(KEY_ESCAPE);g._process(0.);g.hud.road_reclaim_requested.emit()
	assert(g.sim.roads[GAP] and g.sim.elapsed_ticks==before[3])
	key(KEY_ESCAPE);g._process(0.)
	input_click(g.hud._road_reclaim_button.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.roads.has(GAP) and g.sim.cells[GAP]=="rubble" and g.sim.rubble_depth[GAP]==1 and not g.sim.structures[AIR].powered and g.sim.oxygen_rate()<0)
	assert(not g.world.roads.has(GAP) and g.world.kinds[GAP]=="rubble" and before==[g.sim.ore,g.sim.crystals,g.sim.revealed,g.sim.elapsed_ticks])
	assert(not g.hud._road_reclaim_button.visible and not g.world._structure_selector.visible)
	assert(not g.sim.remove_field_road(GAP) and g.sim.rubble_depth[GAP]==1 and g.sim.ore==before[0])
	key(KEY_F5);assert(Save.read_slot().state.rubble_depth[GAP]==1)
	print("FIELD_ROAD_REMOVAL_ACTUAL real M21 path turns to 1 rubble, power and air stop, stock/fog/time unchanged, saved")
	quit()

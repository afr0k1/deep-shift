extends "res://tests/campaign_field_belt_frontend_test.gd"
const PLANT:=Vector2i(3,7)
const SUPPORT:=Vector2i(2,8)
const WORKSHOP:=Vector2i(2,7)
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode)
	g.world.tile_pressed.emit(c)
func inspect_cell(c:Vector2i):
	g.world.focus_cell(c,7.,-.7);g.world.render(g.sim,0.)
	cell(c,KEY_1);await process_frame
	g._process(0.);await process_frame
func focus_worker(i:int)->bool:
	g.world.focus_cell(g.sim.workers[i].cell,6.5,-.7)
	g.world.render(g.sim,0.)
	return select_worker(i)
func layout_probe():
	var cases:=0
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["auto","compact","large"]:
			g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode)
			g._process(0.);await process_frame
			var occupant:Button=g.hud._occupant_action
			assert(occupant.is_visible_in_tree() and not occupant.disabled)
			var rect:=occupant.get_global_rect()
			assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(rect))
			for child in g.hud._inspection.get_children():
				if child is Button and child!=occupant and child.is_visible_in_tree():
					assert(not child.get_global_rect().intersects(rect),"occupant overlaps "+child.text)
			cases+=1
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto")
	await process_frame;await process_frame;g._process(0.)
	print("M24_WORKSHOP_OCCUPANT_LAYOUT_OK ",cases," actual workshop cases")
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		if "earned" in args:assert(Campaign.entry("m24",g.completed).unlocked)
		else:
			for i in range(1,24):g.completed.append("m%02d"%i)
		g._show_menu();await process_frame
		await launch_row(23,"earned" in args);g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
		act("power_station",PLANT);act("support_station",SUPPORT);act("upgrade",SUPPORT)
		for tile in [Vector2i(1,8),Vector2i(1,7)]:act("road",tile)
		g.hud.select_mode("upgrade_station")
		while g._dock_facing!=Vector2i.LEFT:g.hud.dock_orientation_requested.emit()
		act("upgrade_station",WORKSHOP)
		assert(g.sim.structures.get(WORKSHOP,{}).get("powered",false))
		for i in 720:g.sim.advance(.05);g._update_fog()
		g._process(0.)
		assert(g.sim.structures[PLANT].get("integrity",100)==30 and not g.sim.structures[WORKSHOP].powered)
		g.world.focus_cell(Vector2i(2,2),8.,-.7);g.world.render(g.sim,0.)
		cell(Vector2i(2,2),KEY_1)
		clock_until("freshly mined crystal",func():return g.sim.crystals>=1,75.)
		act("road",Vector2i(1,6));act("power_station",Vector2i(2,6))
		assert(g.sim.structures.get(Vector2i(2,6),{}).get("powered",false) and g.sim.structures[WORKSHOP].powered)
		await inspect_cell(WORKSHOP)
		var train:Button=g.hud._training
		assert(train.is_visible_in_tree() and not train.disabled)
		input_click(train.get_global_rect().get_center());await process_frame
		clock_until("actual engineer course",func():return g.sim.workers.any(func(w):return w.get("engineer",false)),40.)
		var ix:int=g.sim.workers.find_custom(func(w):return w.get("engineer",false))
		assert(ix>=0)
		if "course-save" in args:
			key(KEY_F5);assert(Save.read_slot().state.workers[ix].engineer)
			print("M24_SINGLE_ENGINEER_AT_WORKSHOP stock=",g.sim.ore,"/",g.sim.crystals," workers=",g.sim.workers.map(func(w):return [w.cell,w.state])," structures=",g.sim.structures.keys()," piles=",g.sim.piles)
			quit();return
		# The engineer is inside the workshop's opaque hull. Use the
		# real inspection's existing occupant action rather than a synthetic selection.
		await inspect_cell(WORKSHOP)
		assert(g.hud._occupant_action.is_visible_in_tree() and not g.hud._occupant_action.disabled)
		await layout_probe()
		input_click(g.hud._occupant_action.get_global_rect().get_center());await process_frame
		assert(g._selected_miner==ix)
		print("M24_WORKSHOP_OCCUPANT_SELECTED actual HUD engineer action")
		var shovel:Button=g.hud._miner_buttons["shovel"][0]
		assert(not shovel.disabled)
		input_click(shovel.get_global_rect().get_center());await process_frame
		clock_until("engineer manually collects second tool",func():return g.sim.workers[ix].tools.has("shovel"),35.)
		assert(g.sim.workers[ix].tools.size()==2 and g.sim.workers[ix].belt_level==0)
		await inspect_cell(PLANT)
		assert(g.hud._repair.is_visible_in_tree() and not g.hud._repair.disabled)
		input_click(g.hud._repair.get_global_rect().get_center());await process_frame
		assert(g.hud._status.text.contains("Пояс заполнен") and g.hud._status.text.contains("ключ"))
		for i in 180:g._process(1./30.)
		assert(PLANT in g.sim.pending_repairs() and g.sim.structures[PLANT].integrity==30)
		assert(g.sim.workers.filter(func(w):return w.get("engineer",false)).size()==1)
		assert(g.sim.workers.all(func(w):return not w.tools.has("spanner") and w.get("tool_pending","")!="spanner"))
		assert(focus_worker(ix) and g.hud._belt_action.text.begins_with("2/2"))
		var belt:Button=g.hud._belt_action;assert(not belt.disabled)
		input_click(belt.get_global_rect().get_center());await process_frame
		clock_until("engineer gets third slot",func():return g.sim.workers[ix].belt_level==1,40.)
		clock_until("qualified engineer physically fetching wrench",func():return g.sim.workers[ix].state=="fetching_tool" and g.sim.workers[ix].get("tool_pending")=="spanner",15.)
		assert(not g.sim.workers[ix].tools.has("spanner") and PLANT in g.sim.pending_repairs())
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("M24_ENGINEER_FULL_BELT_SAVED real plant30, engineer2/2 held repair, extra slot earned, physical key route")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and PLANT in g.sim.pending_repairs() and g.sim.structures[PLANT].integrity==30)
		var ix:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner")
		assert(ix>=0 and g.sim.workers[ix].engineer and g.sim.workers[ix].belt_level==1 and g.sim.workers[ix].tools.size()==2)
		var held:=false
		for i in 1800:
			g._process(1./30.)
			var w:Dictionary=g.sim.workers[ix]
			if w.state=="fetching_tool" and w.cell==g.sim.base and w.path.is_empty() and w.progress>=.42:
				var mesh:Node3D=g.world.miners[ix].get_node_or_null("Suit/ArmRight/GripRight/RepairTool")
				held=held or (mesh!=null and mesh.visible)
			if g.sim.structures[PLANT].get("integrity",100)==100:break
		assert(held and g.sim.workers[ix].tools.size()==3 and g.sim.workers[ix].tools.has("spanner") and g.sim.structures[PLANT].get("integrity",100)==100 and g.sim.structures[PLANT].powered)
		assert(g.sim.workers.filter(func(w):return w.tools.has("spanner")).size()==1)
		print("M24_ENGINEER_FULL_BELT_COLD_OK three slots with actual wrench model, natural plant30->100 powered")
		quit();return
	assert(false,"required mode")

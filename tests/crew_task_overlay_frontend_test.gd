extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
func focus_worker(i:int):
	g.world.focus_cell(g.sim.workers[i].cell,6.5);g.world.render(g.sim,0.)
func glyph(i:int,expected:String):
	focus_worker(i)
	var plate:Node3D=g.world._crew_vitals.get(i)
	assert(is_instance_valid(plate) and plate.visible)
	var action:Node3D=plate.get_node("Action")
	assert(action.visible and action.get_meta("task")==expected,str(action.get_meta("task"))+" != "+expected)
	var sprite:Sprite3D=action.get_node("Glyph")
	assert(sprite.texture==g.world._crew_action_icons[expected] and sprite.texture!=null and not sprite.no_depth_test and not sprite.shaded and sprite.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
func layouts():
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["auto","compact","large"]:
			g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
			var h=g.hud;var r:Rect2=h._crew_vitals_button.get_global_rect()
			assert(h._crew_vitals_button.visible and Rect2(Vector2.ZERO,Vector2(root.size)).encloses(r))
			for panel:Control in [h._head,h._foot,h._rail,h._steering,h._flight,h._inspection,h._priority,h._defense_button]:
				if panel.is_visible_in_tree():assert(not r.intersects(panel.get_global_rect()),str(size)+" "+mode+" button="+str(r)+" overlaps "+str(panel.name)+" "+str(panel.get_global_rect()))
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
func launch_mission(id:String,row:int):
	g.menu.mission_selected.emit(id);g.set_process(false);g._process(0.)
	assert(g.current_id==id and g.hud._crew_vitals_button.visible and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(0);g.set_process(false);g._process(0.)
	assert(g.current_id=="m01" and g.hud._crew_vitals_button.visible and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	var stock_before:Array=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.revealed.duplicate()]
	input_click(g.hud._crew_vitals_button.get_global_rect().get_center());await process_frame;g._process(0.)
	glyph(0,"crew_idle")
	assert(stock_before==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.revealed] and not g.world._crew_vitals[0].get_node("Shield").visible and not g.world._crew_vitals[0].get_node("Food").visible)
	await layouts()
	g.world.focus_cell(Vector2i(4,4),7.0);g.world.render(g.sim,0.);cell(Vector2i(4,4),KEY_1)
	clock_until("natural hand drilling",func():return g.sim.workers.any(func(w):return w.state=="digging" and w.target==Vector2i(4,4) and w.progress>0.),22.)
	var digger:int=g.sim.workers.find_custom(func(w):return w.state=="digging" and w.target==Vector2i(4,4))
	glyph(digger,"dig")
	clock_until("physical loose passage opened",func():return g.sim.cells[Vector2i(4,4)]=="floor",30.)
	for c in [Vector2i(7,6),Vector2i(4,7)]:
		g.world.focus_cell(c,7.0);g.world.render(g.sim,0.);cell(c,KEY_1)
	var ore:=false;var crystal:=false
	for n in 1800:
		g._process(1./30.)
		for i in g.sim.workers.size():
			var w:Dictionary=g.sim.workers[i]
			if w.cargo=="ore" and not ore:glyph(i,"crew_ore");ore=true
			if w.cargo=="crystal" and not crystal:glyph(i,"crew_crystal");crystal=true
		if ore and crystal:break
	assert(ore and crystal and not g.sim.finished and not g.sim.failed)
	key(KEY_F3);g._process(0.);assert(g.world._crew_vitals.is_empty())
	key(KEY_F1);g._process(0.);assert(g.world.crew_vitals_enabled)
	key(KEY_F5);assert(not Save.read_slot().is_empty())
	g.hud.menu_requested.emit();g.menu.continue_requested.emit();g.set_process(false);g._process(0.)
	assert(not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty() and not g.hud._crew_vitals_button.button_pressed)
	print("M01_CREW_ACTION_ACTUAL_OK default off, idle, actual drilling, real ore and crystal carried, first-person guard and Continue resets; 12 layouts")
	launch_mission("m03",2);key(KEY_U);g._process(0.)
	clock_until("real cave-in rubble",func():return g.sim.cells[Vector2i(6,4)]=="rubble",25.)
	g.world.focus_cell(Vector2i(6,4),7.0);g.world.render(g.sim,0.);cell(Vector2i(6,4),KEY_1)
	clock_until("actual worker fetches shovel",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending","")=="shovel"),15.)
	var shovel:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending","")=="shovel")
	glyph(shovel,"crew_shovel")
	clock_until("actual worker shovels rubble",func():return g.sim.workers.any(func(w):return w.state=="digging" and w.target==Vector2i(6,4) and w.progress>0.),35.)
	shovel=g.sim.workers.find_custom(func(w):return w.state=="digging" and w.target==Vector2i(6,4) and w.progress>0.)
	glyph(shovel,"crew_shovel")
	g.world.focus_cell(Vector2i(6,3),7.0);g.world.render(g.sim,0.);cell(Vector2i(6,3),KEY_H)
	clock_until("actual hammer fetched or reinforcement underway",func():return g.sim.workers.any(func(w):return w.state=="reinforcing" or (w.state=="fetching_tool" and w.get("tool_pending","")=="hammer")),20.)
	var hammer:int=g.sim.workers.find_custom(func(w):return w.state=="reinforcing" or (w.state=="fetching_tool" and w.get("tool_pending","")=="hammer"))
	glyph(hammer,"reinforce")
	clock_until("actual hammer reinforces the wall",func():return g.sim.workers.any(func(w):return w.state=="reinforcing" and w.target==Vector2i(6,3) and w.progress>0.),35.)
	hammer=g.sim.workers.find_custom(func(w):return w.state=="reinforcing" and w.target==Vector2i(6,3) and w.progress>0.)
	glyph(hammer,"reinforce")
	key(KEY_U);g._process(0.);assert(g.world._crew_vitals.is_empty() and not g.hud._crew_vitals_button.button_pressed)
	print("M03_CREW_ACTION_ACTUAL_OK genuine collapse, tool fetching, actual shovel and hammer, toggle clears")
	launch_mission("m24",23);await layouts()
	print("M24_CREW_ACTION_LAYOUT_OK 12 layouts on defense-capable campaign map")
	quit()

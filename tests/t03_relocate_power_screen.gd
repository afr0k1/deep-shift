extends "t01_t03_first_shift_screen.gd"
const PLANT=Vector2i(5,3)
const ROAD=Vector2i(4,3)
const PAD=Vector2i(3,2)
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="t03" and g.sim.ore==4 and g.sim.crystals==0 and g.sim.workers[1].cell==PLANT)
	assert(g.sim.structures[PAD].level==2 and g.sim.building_return_value(PAD)==Vector2i(8,0))
	print("START ",g.hud._objective.text)
	cell(ROAD,KEY_1);g._process(0.);assert(g.hud._road_reclaim_button.disabled)
	cell(PLANT,KEY_1);g._process(0.);assert(g.hud._return_action.disabled)
	await process_frame
	var occupant:Button=g.hud._occupant_action
	assert(occupant.is_visible_in_tree() and not occupant.disabled)
	assert("Выбрать шахтёра" in g.hud._objective.text and "ПКМ на пол" in g.hud._objective.text)
	await shot("00-worker-blocks-station")
	input_click(occupant.get_global_rect().get_center());assert(g._selected_miner==1)
	var d:=Vector2.INF
	for ground in [Vector2i(6,3),Vector2i(6,4),Vector2i(7,4),Vector2i(4,4),Vector2i(7,3),Vector2i(6,2)]:
		if g.sim.cells.get(ground)!="floor":continue
		d=screen_cell(ground)
		if d.is_finite() and not g.hud.blocks_crew_pointer(d):break
	assert(d.is_finite())
	btn(MOUSE_BUTTON_RIGHT,d,true);btn(MOUSE_BUTTON_RIGHT,d,false)
	clock_until("worker freed old station",func():return g.sim.workers[1].state=="idle" and g.sim.building_return_error(PLANT).is_empty(),30.)
	cell(PLANT,KEY_1);g._process(0.);await process_frame
	var b:Button=g.hud._return_action;assert(b.visible and not b.disabled)
	assert("На корабль" in g.hud._objective.text and not "ПКМ на пол" in g.hud._objective.text)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g._evacuation_dialog.visible and g._evacuation_dialog.get_cancel_button().has_focus())
	await shot("01-confirm")
	await dialog_button(g._evacuation_dialog.get_cancel_button());assert(not g._evacuation_dialog.visible and g.sim.structures.has(PLANT) and g.sim.piles.is_empty())
	input_click(b.get_global_rect().get_center());await process_frame
	await dialog_button(g._evacuation_dialog.get_ok_button())
	assert(not g.sim.structures.has(PLANT) and g.sim.piles[PLANT].ore==12 and g.sim.piles[PLANT].crystal==2 and g.sim.ore==4 and g.sim.crystals==0)
	assert(not g.sim._has_powered_building("power_station") and g.sim._connected.has(PAD))
	print("PAID FLOOR ",g.sim.piles[PLANT]," depot=",g.sim.ore," pad connected=",g.sim._connected.has(PAD)," pad powered=",g.sim.structures[PAD].powered)
	g._process(0.0);await shot("02-materials-on-floor")
	key(KEY_F5);key(KEY_ESCAPE);await process_frame
	for mb in g.pause_menu._buttons:
		if mb.text=="Главное меню":input_click(mb.get_global_rect().get_center());break
	await process_frame;input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(not g.sim.structures.has(PLANT) and g.sim.piles[PLANT].ore==12 and g.sim.piles[PLANT].crystal==2 and g.sim.ore==4)
	cell(ROAD,KEY_1);g._process(0.);await process_frame
	var rb:Button=g.hud._road_reclaim_button;assert(rb.visible and not rb.disabled)
	input_click(rb.get_global_rect().get_center());g._process(0.);assert(not g.sim.roads.has(ROAD) and g.sim.ore==6 and g.sim.roads.has(Vector2i(3,3)) and g.sim._connected.has(PAD))
	clock_until("haul 12 ore and 2 crystals",func():return g.sim.ore==18 and g.sim.crystals==2 and not g.sim.piles.has(PLANT),220.)
	cell(ROAD,KEY_3);clock_until("closer new station",func():return g.sim.structures.get(ROAD,{}).get("powered",false),210.)
	assert(g.sim.ore==6 and g.sim.crystals==0 and g.sim._connected.has(PAD) and not g.sim.finished)
	cell(ROAD,KEY_7);g._process(0.);await process_frame
	assert(g.sim.finished and g.sim.ore==1 and g.sim.structures[ROAD].level==2)
	await shot("03-won")
	print("T03_RELOCATED_OK 4 depot -> physical 12 ore 2 crystals only -> 2 road -> haul -> rebuild -> upgrade with 1 ore left; no vein, no duplicate, cleared occupied site and canceled first")
	g.queue_free();await process_frame;quit()
func dialog_button(b:Button):
	var dlg:Window=g._evacuation_dialog
	var p:=Vector2(dlg.position)+b.get_global_transform_with_canvas()* (b.size/2)
	print("DIALOG ",b.text," child=",b.get_global_rect()," window=",dlg.position," final=",p)
	input_click(p)
	await process_frame;await process_frame

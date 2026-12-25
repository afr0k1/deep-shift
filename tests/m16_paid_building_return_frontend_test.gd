extends "res://tests/full_power_activity_frontend_test.gd"
const EXTRA:=Vector2i(2,7)
var spent_blocked:=false
func inspect_building(c:Vector2i):
	act("dig",c);g._process(0.);await process_frame
	assert(g._selected_structure==c)
func confirm_btn(b:Button):
	var dlg:Window=g._evacuation_dialog
	input_click(Vector2(dlg.position)+b.get_global_transform_with_canvas()*(b.size/2.))
	await process_frame;await process_frame
func fuel_order(c:Vector2i):
	await inspect_building(c)
	assert(g.hud._energy_action.visible and not g.hud._energy_action.disabled)
	input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "legacy" in args or "collect" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m16" and g.sim.field_building_return() and not g.sim.classic_building_return())
		if "legacy" in args:
			assert(g.sim.structures.has(PLANT16) and g.sim.building_return_value(PLANT16)==Vector2i.ZERO)
			await inspect_building(PLANT16);assert(not g.hud._return_action.visible)
			await fuel_order(PLANT16)
			clock_until("old physical plant fuels normally",func():return g.sim.structures[PLANT16].powered,20.)
			for i in g.sim.workers.size():
				if g.sim.workers[i].cell in [EXTRA,Vector2i(3,7)]:move_to(i,Vector2i(1,6))
			act("road",Vector2i(3,7));assert(g.sim.roads.get(Vector2i(3,7),false))
			act("support_station",EXTRA);g._process(0.);await process_frame
			assert(g.sim.structures.get(EXTRA,{}).get("powered",false) and g.sim.building_return_value(EXTRA)==Vector2i(2,1) and g.sim.building_return_value(PLANT16)==Vector2i.ZERO,g.sim.message)
			key(KEY_F5);assert(Save.read_slot().state.structures[EXTRA].building_paid==Vector2i(2,1))
			print("M16_FIELD_RETURN_LEGACY_OK older paid-but-unrecorded plant not gifted receipt; genuine new support purchase gets exact receipt")
			quit();return
		assert(not g.sim.structures.has(PLANT16) and g.sim.piles[PLANT16]=={"ore":2,"crystal":1,"return_crystal":1} and g.sim.discharged_crystals==1)
		var stock:=[g.sim.ore,g.sim.crystals]
		assert(not g.sim.auto_collect);g.hud.priority_requested.emit("toggle_auto_collect")
		clock_until("actual returned ore and crystal are carried to store",func():return not g.sim.piles.has(PLANT16) and g.sim.ore>=stock[0]+2 and g.sim.crystals>=stock[1]+1,30.)
		assert([g.sim.ore,g.sim.crystals]==[stock[0]+2,stock[1]+1] and g.sim.discharged_crystals==1)
		g.hud.priority_requested.emit("toggle_auto_collect");assert(not g.sim.auto_collect)
		for i in g.sim.workers.size():
			if g.sim.workers[i].cell in [PLANT16,Vector2i(1,8)]:move_to(i,Vector2i(1,6))
		await full_station(PLANT16,Vector2i.DOWN);verify(PLANT16,false)
		assert(g.sim.building_return_value(PLANT16)==Vector2i(2,1) and [g.sim.ore,g.sim.crystals]==stock)
		await fuel_order(PLANT16);clock_until("rebuilt station actually receives new fuel",func():return g.sim.structures[PLANT16].powered,20.)
		verify(PLANT16,true);assert(g.sim.crystals==stock[1]-1 and g.sim.discharged_crystals==1)
		key(KEY_F5)
		print("M16_FIELD_RETURN_COLD_REBUILD_OK physical return stock ",stock," +2 ore/+1 charge -> real rebuild, new paid receipt and measured fuel, spent cargo unchanged")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(15);g.set_process(false);g._process(0.)
	assert(g.current_id=="m16" and g.sim.field_building_return() and not g.sim.classic_building_return())
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	for i in g.sim.workers.size():
		if g.sim.workers[i].cell in [Vector2i(3,9),Vector2i(2,9),Vector2i(1,8),PLANT16]:move_to(i,Vector2i(1,6))
	for c in [Vector2i(3,9),Vector2i(2,9)]:act("road",c);assert(g.sim.roads.has(c))
	await full_station(PLANT16,Vector2i.DOWN)
	assert(g.sim.building_return_value(PLANT16)==Vector2i(2,1) and not g.sim.structures[PLANT16].powered)
	var data:=Save.capture("m16",g.sim)
	assert(not Save._prepare(data).is_empty())
	var tampered:Dictionary=data.duplicate(true);tampered.state.structures[PLANT16].building_paid=Vector2i(3,1);assert(Save._prepare(tampered).is_empty())
	tampered=data.duplicate(true);tampered.state.resource_priority.erase("field_building_return");assert(Save._prepare(tampered).is_empty())
	var stock:int=g.sim.crystals
	await fuel_order(PLANT16);assert(g.hud._return_action.visible and g.hud._return_action.disabled)
	clock_until("real full station charges",func():return g.sim.structures[PLANT16].powered,20.)
	await inspect_building(PLANT16);assert(g.hud._return_action.visible and g.hud._return_action.disabled and not g.sim.building_return_error(PLANT16).is_empty())
	assert(not g.sim.request_return_building(PLANT16) and g.sim.crystals==stock-1)
	g.sim.mechanism_audio_event.connect(func(cue,site):
		if cue=="crystal_depleted" and site==PLANT16:
			spent_blocked=g.sim.spent_at_station.has(PLANT16) and not g.sim.building_return_error(PLANT16).is_empty())
	clock_until("depleted crystal physically returned",func():return g.sim.discharged_crystals==1,30.)
	assert(spent_blocked and not g.sim.structures[PLANT16].powered)
	for i in g.sim.workers.size():
		if g.sim.workers[i].cell in [PLANT16,Vector2i(1,8),Vector2i(2,9)]:move_to(i,Vector2i(1,6))
	await inspect_building(PLANT16)
	var action:Button=g.hud._return_action;assert(action.visible and not action.disabled,g.sim.building_return_error(PLANT16))
	var before:=[g.sim.ore,g.sim.crystals,g.sim.discharged_crystals,g.sim.revealed.duplicate()]
	input_click(action.get_global_rect().get_center());await process_frame
	assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("2 руды и 1") and g._evacuation_dialog.get_cancel_button().has_focus())
	await confirm_btn(g._evacuation_dialog.get_cancel_button())
	assert(g.sim.structures.has(PLANT16) and not g.sim.piles.has(PLANT16))
	input_click(action.get_global_rect().get_center());await process_frame;await confirm_btn(g._evacuation_dialog.get_ok_button());g._process(0.)
	assert(not g.sim.structures.has(PLANT16) and g.sim.piles[PLANT16]=={"ore":2,"crystal":1,"return_crystal":1})
	assert(before==[g.sim.ore,g.sim.crystals,g.sim.discharged_crystals,g.sim.revealed] and not g.sim.roads[Vector2i(2,9)])
	assert(not g.sim.request_return_building(PLANT16))
	key(KEY_F5);assert(Save.read_slot().state.piles[PLANT16].return_crystal==1)
	print("M16_FIELD_RETURN_ACTUAL active and spent locked; genuine 2+1 purchase, cancel then confirm, exact physical pile, no stock/fog grant, strict receipt guard")
	quit()

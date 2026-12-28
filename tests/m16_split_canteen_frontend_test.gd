extends "res://tests/campaign_field_belt_frontend_test.gd"
const PLANT:=Vector2i(2,8)
const AIR:=Vector2i(2,7)
const PASS:=Vector2i(13,8)
func inspect(i:int):
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(select_worker(i));g._process(0.)
func at(c:Vector2i,k:Key):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,k)
func go():
	await setup();var args:=OS.get_cmdline_user_args()
	if "prepare" in args:
		assert(Campaign.entry("m16",g.completed).unlocked);await launch_row(15,true);g.set_process(false);g._process(0.)
		assert(g.sim.food_enabled and g.sim.battery_mode and g.sim.cells[PASS]=="wall" and g.sim.oxygen_remaining<0.)
		if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
		at(PLANT,KEY_3);at(PLANT,KEY_1);var energy:Button=g.hud._energy_action
		assert(energy.is_visible_in_tree() and not energy.disabled)
		input_click(energy.get_global_rect().get_center());clock_until("charged crystal physically powers western generator",func():return g.sim.structures[PLANT].powered,25.)
		at(AIR,KEY_5);assert(g.sim.structures[AIR].powered)
		for f in 480:g._process(1./30.)
		assert(not g.sim.finished and not g.sim.failed and g.sim.cells[PASS]=="wall")
		var west:int=g.sim.workers.find_custom(func(k):return k.cell.x<13 and k.state=="idle")
		var east:int=g.sim.workers.find_custom(func(k):return k.cell.x>13 and k.state=="idle")
		assert(west>=0 and east>=0 and g.sim.workers[east].nutrition<.98)
		inspect(west);assert(not g.hud._food_action.disabled and g.sim.can_feed_worker(west))
		inspect(east);assert(not g.sim.can_feed_worker(east) and g.sim.workers[east].state=="idle")
		print("M16_SPLIT_MEAL_OLD_CARD e=",east," at ",g.sim.workers[east].cell," station=",AIR," says ",g.hud._food_action.text," disabled=",g.hud._food_action.disabled)
		if "old" in args:
			assert(g.hud._food_action.text=="Покормить" and not g.hud._food_action.disabled)
			input_click(g.hud._food_action.get_global_rect().get_center());await process_frame
			assert(g.sim.workers[east].state=="idle" and g.sim.message.contains("доступная"))
		else:assert(g.hud._food_action.text=="Нет пути" and g.hud._food_action.disabled)
		key(KEY_F5);assert(Save.read_slot().state.cells[PASS]=="wall" and Save.read_slot().state.structures[AIR].powered)
		print("M16_SPLIT_MEAL_BLOCKED_SLOT actual split, western eats/eastern cannot");quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m16" and g.sim.structures[AIR].powered)
	if "finish" in args:
		var j:int=g.sim.workers.find_custom(func(k):return k.state=="feeding" and k.target==AIR)
		assert(j>=0 and not g.sim.workers[j].path.is_empty() and g.sim.workers[j].cell.x>=13)
		var food:float=g.sim.workers[j].nutrition
		clock_until("same eastern miner physically reaches western serving bay",func():return g.sim.workers[j].state=="feeding" and g.sim.workers[j].progress>.2,60.)
		assert((g.sim.workers[j].cell-AIR).length_squared()==1 and g.sim.workers[j].nutrition<=food and g.world.miners[j].get_node("Meal").visible)
		clock_until("full only after eating",func():return g.sim.workers[j].state=="idle" and g.sim.workers[j].nutrition>=.995,6.)
		print("M16_SPLIT_MEAL_COMPLETE worker=",j," actual bay=",g.sim.workers[j].cell);quit();return
	var west:int=g.sim.workers.find_custom(func(k):return k.cell.x<13 and k.state=="idle")
	var east:int=g.sim.workers.find_custom(func(k):return k.cell.x>13 and k.state=="idle")
	assert(g.sim.cells[PASS]=="wall" and g.sim.revealed.has(PASS) and west>=0 and east>=0)
	inspect(east);var b:Button=g.hud._food_action;assert(b.is_visible_in_tree() and b.disabled and b.text=="Нет пути" and b.tooltip_text.contains("пешего пути"))
	if "course" in args:
		input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(g.hud._course_keys.driver.disabled and g.hud._course_keys.driver.tooltip_text.contains("нет разведанного пути"))
		g.hud.personal_course_requested.emit("driver")
		assert(g.sim.workers[east].state=="idle" and g.sim.workers[west].state!="training_driver")
		inspect(west);input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.hud._course_keys.driver.disabled)
		at(PASS,KEY_1);clock_until("worker opens passage to actual courses",func():return g.sim.cells[PASS] in ["floor","rubble"],45.)
		clock_until("east miner free after real cut",func():return g.sim.workers[east].state=="idle",15.)
		if not g.sim.structures[AIR].powered:
			at(PLANT,KEY_1);var energy:Button=g.hud._energy_action;assert(not energy.disabled)
			input_click(energy.get_global_rect().get_center());clock_until("physically recharge the accessible school",func():return g.sim.structures[AIR].powered,25.)
		inspect(east);assert(not g.hud._course_open);input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.hud._course_keys.driver.disabled)
		input_click(g.hud._course_keys.driver.get_global_rect().get_center());await process_frame
		assert(g.sim.workers[east].state=="training_driver" and g.sim.workers[east].target==AIR)
		clock_until("eastern miner becomes driver by walking through breach",func():return g.sim.workers[east].get("driver",false),35.)
		assert(not g.sim.workers[west].get("driver",false))
		print("PERSONAL_COURSE_SPLIT_OK actual east receives Driver only after breach, western colleague untouched");quit();return
	var snapshot:=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.revealed.duplicate(),g.sim.workers.duplicate(true)]
	for f in 75:g._sync_structure_inspection()
	assert(snapshot==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.revealed,g.sim.workers])
	input_click(b.get_global_rect().get_center());assert(g.sim.workers[east].state=="idle")
	inspect(west);assert(b.text=="Покормить" and not b.disabled)
	at(PASS,KEY_1);clock_until("one actual excavation joins both groups",func():return g.sim.cells[PASS] in ["floor","rubble"] and g.sim.workers[east].state=="idle",65.)
	inspect(east);print("SPLIT_MEAL_AFTER_BREACH ",b.text," power=",g.sim.structures[AIR].powered," fuel=",g.sim.station_charge," miner=",g.sim.workers[east].state," raw=",g.sim._feeding_route(g.sim.workers[east])," ready=",g.sim.can_feed_worker(east))
	if not g.sim.structures[AIR].powered:
		assert(b.disabled and b.text=="Нет питания")
		at(PLANT,KEY_1);var energy:Button=g.hud._energy_action;assert(energy.is_visible_in_tree() and not energy.disabled)
		input_click(energy.get_global_rect().get_center());clock_until("next real charged crystal restores station power",func():return g.sim.structures[AIR].powered,25.)
		inspect(east)
	assert(not b.disabled and b.text=="Покормить" and g.sim.can_feed_worker(east))
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.sim.workers[east].state=="feeding" and not g.sim.workers[east].path.is_empty())
	key(KEY_F5);assert(Save.read_slot().state.workers[east].state=="feeding")
	print("M16_SPLIT_MEAL_REACHABLE_SAVED same eastern worker=",east," departs from=",g.sim.workers[east].cell," through genuine breach");quit()

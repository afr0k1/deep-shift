extends "res://tests/worker_name_frontend_test.gd"
const LEAD:="Искра"
const School:=Vector2i(2,7)
func choose(ix:int):
	for j in 12:
		if select_worker(ix):return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"cannot pick visible veteran")
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "before" in a:
		assert(g.crew_service.roster.is_empty())
		g.completed=["m01","m02","m03","m04","m05","m06","m07","m08","m09","m10","m11"]
		g._show_menu();await process_frame;await launch_row(11);g.set_process(false);g._process(0.)
		cell(Vector2i(2,8),KEY_3);cell(School,KEY_5);assert(g.sim.structures[School].powered)
		var ix:=0;await upgrade(ix);clock_until("worker earns a personal third belt slot",func():return g.sim.workers[ix].belt_level==1,30.)
		g.world.miner_pressed.emit(ix);await open_name(ix)
		g._name_edit.text=LEAD;dialog_key(KEY_ENTER);await process_frame;assert(g._worker_names.get(ix)==LEAD)
		var dest:=Vector2i(7,7);assert(g.sim.revealed.has(dest) and g.sim.cells[dest]=="floor")
		g.world.miner_pressed.emit(ix);g.world.ground_command.emit(dest)
		clock_until("named worker walks farther than available colleagues",func():return g.sim.workers[ix].cell==dest and g.sim.workers[ix].state=="idle",20.)
		var selected=g.sim._workshop_bay_route(g.sim.workers[ix],School);assert(selected!=null)
		var faster:Array=[]
		for j in g.sim.workers.size():
			var w=g.sim.workers[j]
			if j==ix or w.state!="idle":continue
			var route=g.sim._workshop_bay_route(w,School)
			if route!=null and route.size()<selected.size():faster.append(j)
		assert(not faster.is_empty())
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m12" and slot.worker_names[ix]==LEAD)
		cell(School,KEY_1);await process_frame;input_click(g.hud._transport_action.get_global_rect().get_center());await process_frame
		var taught:int=g.sim.workers.find_custom(func(w):return w.state=="training_driver")
		assert(taught in faster and not g.sim.workers[ix].get("driver",false) and g.sim.workers[ix].state=="idle")
		print("PERSONAL_COURSE_BASELINE_OK named ",ix," path=",selected.size()," old building picked ",taught," faster=",faster);quit();return
	var old:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m12" and g._worker_names.get(0)==LEAD and g.sim.workers[0].belt_level==1)
	if "graduate" in a:
		assert(g.sim.workers[0].state=="training_driver" and g.sim.workers[0].target==School and is_equal_approx(g.sim.workers[0].progress,old.state.workers[0].progress))
		clock_until("same named worker graduates",func():return g.sim.workers[0].get("driver",false),20.)
		assert(g.crew_service.earned[0]==65 and g.sim.workers.filter(func(w):return w.get("driver",false)).size()==1)
		choose(0);await courses()
		assert(g.hud._course_keys.driver.disabled and g.hud._course_keys.driver.tooltip_text.contains("Уже обучен"))
		await courses()
		for c in [Vector2i(10,4),Vector2i(11,4),Vector2i(18,4)]:
			cell(c,KEY_1);clock_until("open a dry gallery",func():return g.sim.cells[c] in ["floor","rubble"],50.)
		for wave in 140:
			if g.sim.finished or g.sim.failed:break
			for c in g.sim.revealed:
				if g.sim.queued.size()>=10:break
				if g.sim.cells[c]=="crystal" and not g.sim.queued.has(c) and g.sim._route(g.sim.base,c,true)!=null:
					var at:=screen_cell(c)
					if at.is_finite():key(KEY_1);input_click(at)
			for k in 75:
				if not g.sim.finished:g._process(1./30.)
		assert(g.sim.finished and not g.sim.failed and g.sim.crystals==20 and g.crew_service.roster.get("m12:0")==65)
		print("PERSONAL_COURSE_GRADUATE_OK named chosen 0, real Driver and belt, victory 20/20");quit();return
	assert(g.sim.workers[0].cell==Vector2i(7,7) and g.sim.workers.all(func(w):return not w.get("driver",false)))
	if "dark" in a:
		cell(School,KEY_1);await process_frame;var power:Button=g.hud._power_action
		assert(power.is_visible_in_tree() and not power.disabled);input_click(power.get_global_rect().get_center());await process_frame
		assert(not g.sim.structures[School].powered)
		choose(0);await courses();assert(g.hud._course_keys.driver.disabled and g.hud._course_keys.driver.tooltip_text.contains("нет питания"))
		g.hud.personal_course_requested.emit("driver")
		assert(g.sim.workers.all(func(w):return w.state!="training_driver"))
		print("PERSONAL_COURSE_DARK_OK cannot assign or substitute at dark station");quit();return
	if "occupied" in a:
		cell(School,KEY_1);await process_frame;input_click(g.hud._transport_action.get_global_rect().get_center());await process_frame
		var b:int=g.sim.workers.find_custom(func(w):return w.state=="training_driver")
		assert(b!=0 and b>=0)
		choose(0);await courses();assert(g.hud._course_keys.driver.disabled and g.hud._course_keys.driver.tooltip_text.contains("другого"))
		g.hud.personal_course_requested.emit("driver");assert(g.sim.workers[b].state=="training_driver" and g.sim.workers[0].state=="idle")
		print("PERSONAL_COURSE_OCCUPIED_OK keeps existing course, no silent reassignment");quit();return
	choose(0)
	if "busy" in a:
		g.world.ground_command.emit(Vector2i(7,6));assert(g.sim.workers[0].state!="idle")
		await courses();assert(g.hud._course_keys.driver.disabled and g.hud._course_keys.driver.tooltip_text.contains("задание"))
		g.hud.personal_course_requested.emit("driver")
		assert(g.sim.workers.all(func(w):return w.state!="training_driver"))
		print("PERSONAL_COURSE_BUSY_OK does not cancel journey or send a substitute");quit();return
	await courses();var train:Button=g.hud._course_keys.driver
	assert(train.is_visible_in_tree() and not train.disabled and not g.hud._miner_buttons.shovel[0].is_visible_in_tree() and g.hud._miner_label.text.contains(LEAD))
	key(KEY_SPACE);input_click(train.get_global_rect().get_center());await process_frame;assert(g.paused and g.sim.workers[0].state=="idle");key(KEY_SPACE)
	input_click(train.get_global_rect().get_center());await process_frame
	assert(not g.hud._course_open and g.sim.workers[0].state=="training_driver" and g.sim.workers[0].target==School and g.sim.workers.filter(func(w):return w.state=="training_driver").size()==1)
	clock_until("named trainee at the actual school before graduation",func():return g.sim.workers[0].state=="training_driver" and g.sim.workers[0].progress>.2,35.)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[0].state=="training_driver" and slot.worker_names[0]==LEAD and slot.state.workers[0].belt_level==1)
	print("PERSONAL_COURSE_MID_OK picked 0 instead of closer candidates, F5 at ",g.sim.workers[0].cell," progress=",g.sim.workers[0].progress);quit()
func courses():
	var button:Button=g.hud._course_action;assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)

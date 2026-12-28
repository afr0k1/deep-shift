extends "res://tests/m24_dual_workshop_service_frontend_test.gd"
func power(p:Vector2i,on:bool):
	act("dig",p);await process_frame;assert(g._selected_structure==p)
	var b:Button=g.hud._power_action;assert(b.is_visible_in_tree() and not b.disabled)
	if g.sim.structures[p].powered!=on:input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.structures[p].powered==on)
func open_course(i:int):
	key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i));g._process(0.)
	input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.hud._course_open)
func upgrade_truck(i:int):
	key(KEY_1);assert(pick_rig(g.world.fleets[i],i));g._process(0.);await process_frame
	var b:Button=g.hud._vehicle_action;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim;assert(g.current_id=="m24" and s.structures[SHOP_A].powered and s.structures[SHOP_B].powered)
	if "read" in a:
		var t:int=s.workers.find_custom(func(w):return w.state=="upgrading_vehicle" and w.target==SHOP_A)
		var j:int=s.workers.find_custom(func(w):return w.state=="training_engineer" and w.target==SHOP_B)
		var b:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.state=="idle" and not w.get("vehicle_upgraded",false))
		assert(t>=0 and j>=0 and b>=0 and s.workers[j].course_bay==BAY_B)
		var ore:int=s.ore;var prev:int=s.workers.filter(func(w):return w.get("engineer",false)).size()
		clock_until("independent crane service and course both finish",func():return s.workers[t].get("vehicle_upgraded",false) and s.workers[j].get("engineer",false),40.)
		assert(s.workers[t].cell==BAY_A and s.workers[j].cell==BAY_B and not s.workers[j].has("course_bay") and s.ore==ore and s.workers.filter(func(w):return w.get("engineer",false)).size()==prev+1)
		move_to(j,Vector2i(4,9));await upgrade_truck(b);assert(s.workers[b].target==SHOP_B and s.ore==ore-5)
		clock_until("now-vacant second crane upgrades its own truck",func():return s.workers[b].get("vehicle_upgraded",false),25.)
		assert(s.workers[b].cell==BAY_B and s.workers[t].cell!=BAY_A and s.workers[t].get("vehicle_upgraded",false))
		clock_until("upgraded second truck also clears its own service road",func():return s.workers[b].cell!=BAY_B and s.workers[b].state=="idle",8.)
		assert(s.ore==ore-5)
		print("TWO_CRANES_COLD_OK engineer + truck finished distinct lanes; second truck paid five ore only once lane freed");quit();return
	var t:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.cell==Vector2i(5,6))
	var b:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.cell==Vector2i(4,11))
	var j:int=s.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle" and not w.get("engineer",false))
	assert(t>=0 and b>=0 and j>=0)
	move_to(j,Vector2i(4,9));var ore:int=s.ore
	await power(SHOP_B,false);await upgrade_truck(t);assert(s.workers[t].target==SHOP_A and s.ore==ore-5)
	await open_course(j);var school:Button=g.hud._course_keys.engineer
	assert(school.disabled and school.tooltip_text.contains("место мастерской занято"))
	g.hud.personal_course_requested.emit("engineer");assert(s.workers[j].state=="idle" and s.workers[t].state=="upgrading_vehicle")
	await power(SHOP_B,true);await open_course(j);assert(not school.disabled)
	input_click(school.get_global_rect().get_center());await process_frame;assert(s.workers[j].target==SHOP_B and s.workers[j].course_bay==BAY_B)
	await upgrade_truck(b);assert(s.message.contains("место мастерской занято") and s.message.contains("не списана"))
	assert(s.workers[b].state=="idle" and s.ore==ore-5 and s.workers[j].state=="training_engineer" and s.workers[t].state=="upgrading_vehicle")
	clock_until("two stations actually working together",func():return s.workers[j].progress>.15 and s.workers[t].progress>.15,20.)
	assert(s.workers[j].cell==BAY_B and s.workers[t].cell==BAY_A and s.workers[t].state=="upgrading_vehicle")
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[j].course_bay==BAY_B and slot.state.workers[t].target==SHOP_A)
	var forged:=slot.duplicate(true);forged.state.workers[t].target=SHOP_B;assert(Save._prepare(forged).is_empty())
	print("TWO_CRANES_MID_OK two actual cranes, truck ",t," owns ",BAY_A," selected trainee ",j," owns ",BAY_B," second charge refused, ore ",s.ore);quit()

extends "res://tests/m24_empty_truck.gd"
# Start from "write" of m24_empty_truck.gd: a genuinely purchased, empty Truck.
# Fork the same pre-order save into alarm-on, alarm-off and cold-resume controls.
func miner(i:int):
	g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(i) and g._selected_miner==i)
	g._process(0.);await process_frame
func push_button(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled,b.text)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	await push_button(g.menu._continue_button);g.set_process(false)
	var s=g.sim;assert(g.current_id=="m24" and s.parked_vehicles.size()==1)
	var bay:Vector2i=s.parked_vehicles.keys()[0];var stock:int=s.crystals
	var w:Dictionary=s.workers[0]
	if "setup" in a:
		assert(not s.defense_alert_active and not s.auto_collect and not w.get("driver",false) and s.lava_field_pusher())
		await miner(0);await push_button(g.hud._miner_buttons["pusher"][0])
		clock_until("worker 0 physically gets tool",func():return w.tools.has("pusher") and w.state=="idle",20.)
		if "qualified" in a:
			await miner(0);await push_button(g.hud._course_action);await push_button(g.hud._course_keys["driver"])
			assert(w.state=="training_driver")
			clock_until("selected guard earns own Driver qualification",func():return w.state=="idle" and w.get("driver",false),40.)
		else:
			var route=s._workshop_bay_route(w,SUPPORT,true);assert(route!=null)
			if not route.is_empty():
				await miner(0);var target:Vector2i=route[-1];g.world.focus_cell(target,8.,-.7);g.world.render(s,0.)
				right_click(screen_cell(target));assert(w.state=="direct_move" and w.target==target)
				clock_until("chosen miner reaches school doorstep",func():return w.state=="idle" and w.cell==target,25.)
			assert(s._workshop_bay_route(w,SUPPORT,true).is_empty())
		key(KEY_F5);assert(Save.read_slot().state.workers[0].tools.has("pusher"))
		print("M24_POST_CREW_SETUP guard=",w.cell," trained=",w.get("driver",false)," stock=",stock," truck=",bay);quit();return
	assert(w.tools.has("pusher"))
	if "finish" in a:
		assert(s.defense_alert_active and w.state=="idle")
		var j:int=s.workers.find_custom(func(k):return k.state=="training_driver" or k.state=="boarding_parked")
		assert(j>0);var pos:Vector2=w.pos
		clock_until("same replacement actually drives after cold Continue",func():return s.workers[j].vehicle=="small_truck",50.)
		assert(w.pos==pos and w.state=="idle" and w.vehicle=="" and s.defense_alert_active and not s.parked_vehicles.has(bay) and s.workers[j].vehicle_paid_crystals==2 and s.crystals==stock)
		print("M24_POST_CREW_COLD_OK guard=",0," driver=",j," receipt=2 stock=",stock);quit();return
	if not "off" in a:await push_button(g.hud._defense_button)
	assert(s.defense_alert_active==not ("off" in a))
	if "wait" in a:
		g.world.focus_cell(SUPPORT,8.,-.7);g.world.render(s,0.)
		cell(SUPPORT,KEY_1);await process_frame
		await push_button(g.hud._power_action);assert(not s.structures[SUPPORT].powered)
	if "personal" in a:
		await miner(0);assert(w.get("driver",false) and s.defense_alert_active)
	var post:Vector2=w.pos;g.world.focus_cell(bay,8.,-.7);g.world.render(s,0.)
	var picked:=false
	for k in 12:
		if select_empty(bay):picked=true;break
		key(KEY_Q);g.world.render(s,0.)
	assert(picked)
	if "personal" in a:
		assert(g._selected_miner==0 and g.hud._parking_action.text=="Сесть")
		await push_button(g.hud._parking_action)
		clock_until("named guard manually boards only when selected",func():return w.vehicle=="small_truck",25.)
		assert(s.defense_alert_active and w.vehicle_paid_crystals==2 and s.crystals==stock)
		print("M24_POST_MANUAL_BOARD_OK same qualified guard manually assigned during alarm");quit();return
	assert(g.hud._parking_action.text=="Водитель")
	await push_button(g.hud._parking_action)
	if "wait" in a:
		for f in 180:g._process(1./30.)
		assert(s.parked_vehicles[bay].get("driver_requested",false) and w.state=="idle" and w.pos==post and not s.workers.any(func(k):return k.state in ["boarding_parked","training_driver"]))
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles[bay].driver_requested)
		await push_button(g.hud._defense_button)
		clock_until("alarm off releases already qualified guard without lit school",func():return w.vehicle=="small_truck",25.)
		assert(not s.defense_alert_active and w.vehicle_paid_crystals==2 and s.crystals==stock)
		print("M24_POST_WAIT_OFF_OK dark school; pending 6s, then same driver mounts without retraining");quit();return
	clock_until("crew request assigns named worker",func():return s.workers.any(func(k):return k.state=="training_driver" or k.state=="boarding_parked"),5.)
	var i:int=s.workers.find_custom(func(k):return k.state=="training_driver" or k.state=="boarding_parked")
	print("M24_POST_CREW_ASSIGN index=",i," state=",s.workers[i].state," guard=",w.state," trained=",w.get("driver",false)," alert=",s.defense_alert_active)
	if "off" in a or "baseline" in a:
		assert(i==0)
		quit();return
	assert(i>0 and w.pos==post and w.state=="idle" and w.vehicle=="")
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.state.workers[i].state==s.workers[i].state and slot.state.defense_alert_active and slot.state.workers[0]==w)
	print("M24_POST_CREW_F5_OK alternate=",i);quit()

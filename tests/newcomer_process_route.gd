extends "m02_standard_camera_playthrough.gd"
# Six independent processes share one initially empty profile; only normal inputs change gameplay.
var id:String
var baseline:=false
func label_now()->String:return str(g.hud._objective.text)
func hint(needle:String):
	print("FIELD_HINT ",id," ",needle," -> ",label_now())
	if not baseline:assert(label_now().contains(needle),label_now())
func btn(code,pos,down):
	var e:=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=code;e.pressed=down;root.push_input(e,true)
func select_worker():
	key(KEY_1)
	var pos:Vector3=g.world.miners[0].global_position
	for orbit_try in 16:
		for h in [.42,.7,1.,.2,0.]:
			for dx in [0.,-.23,.23]:
				var p=g.world.cam.unproject_position(pos+Vector3(dx,h,0))
				if not Rect2(Vector2(5,5),Vector2(root.size)-Vector2(10,10)).has_point(p):continue
				g.world._pick(p)
				if g.world._pick_miner(p,g.world._pick_distance_sq)!=0:continue
				input_click(p)
				if g._selected_miner==0:return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"No screen-selectable worker")
func take_tool(tool:String):
	select_worker();g._process(0.)
	var button:Button=g.hud._miner_buttons[tool][0]
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());g._process(0.)
	assert(g.sim.workers[0].get("tool_pending","")==tool)
	clock_until("warehouse pickup: "+tool,func():return tool in g.sim.workers[0].get("tools",[]),30.)
func open_training(i:int):
	if g.menu._page!="training":
		var b:Button
		for node in g.menu._content.get_children():
			if node is Button and node.text=="Обучение":b=node
		assert(b!=null);input_click(b.get_global_rect().get_center());await process_frame
	assert(g.menu._page=="training" and g.menu._rows.size()==8)
	input_click(g.menu._rows[i].get_global_rect().get_center());await process_frame
	var launch:Button=g.menu._rows[i].get_node(g.menu._rows[i].focus_neighbor_right)
	assert(not launch.disabled);input_click(launch.get_global_rect().get_center());await process_frame
	id="t0"+str(i+1);assert(g.current_id==id);g.set_process(false);g._process(0.)

func click_text(scope:Node,caption:String):
	for b in scope.find_children("*","Button",true,false):
		if b.text==caption and b.is_visible_in_tree() and not b.disabled:
			input_click(b.get_global_rect().get_center());return
	assert(false,"Visible button missing: "+caption)
func mark(tag:String):
	await shot(tag)
	print("PROFILE_STAGE ",tag," completed=",g.completed)
func reopen(mission:String):
	assert(g.menu.visible and not g.menu._continue_button.disabled)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id==mission and not g.sim.finished and not g.sim.failed)
func checkpoint(tag:String):
	key(KEY_F5);await process_frame
	await mark(tag)
func report_list():
	await process_frame;await process_frame
	input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
	assert(g.menu.visible)
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	var phase:String=args[0]
	captures=DisplayServer.get_name()!="headless" and args.size()>1
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	print("NEW_PROCESS ",OS.get_process_id()," phase=",phase)
	if phase=="a":
		assert(g.completed.is_empty())
		click_text(g.menu._content,"К первой вылазке");await process_frame
		assert(g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[0]);key(KEY_ESCAPE);await process_frame
		click_text(g.menu._content,"Справочник");await process_frame
		await mark("00-camera-group-guide");key(KEY_ESCAPE);await process_frame
		await open_training(0);select_worker();g._process(0.)
		var dest:=screen_cell(Vector2i(6,2))
		btn(MOUSE_BUTTON_RIGHT,dest,true);btn(MOUSE_BUTTON_RIGHT,dest,false)
		clock_until("rally reached",func():return g.sim.move_goal_reached,30.)
		await checkpoint("01-t01-rally-save")
	elif phase=="b":
		await reopen("t01");assert(g.sim.move_goal_reached and g.completed.is_empty())
		cell(Vector2i(4,1),KEY_1)
		clock_until("T01 store",func():return g.sim.finished and g.sim.delivered_crystals==1,45.)
		await report_list();assert(g.completed.has("t01") and g.menu._page=="training")
		await open_training(1);await take_tool("drill")
		await checkpoint("02-t02-drill-save")
	elif phase=="c":
		await reopen("t02");assert(g.completed.has("t01") and "drill" in g.sim.workers[0].tools)
		cell(Vector2i(4,2),KEY_1)
		clock_until("T02 open passage",func():return g.sim.cells[Vector2i(4,2)]=="rubble",40.)
		await take_tool("shovel");await take_tool("hammer")
		cell(Vector2i(5,2),KEY_1)
		clock_until("T02 store",func():return g.sim.finished and g.sim.delivered_crystals==1,75.)
		await report_list();assert(g.completed.size()==2);key(KEY_ESCAPE);await process_frame
		assert(g.menu._content.get_children().any(func(n):return n is Label and n.text=="Вылазки: 0/25   ·   Обучение: 2/8"))
		await shot("02b-training-is-not-expedition")
		click_text(g.menu._content,"К первой вылазке");await process_frame
		assert(g.menu.visible and g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[0])
		await mark("03-home-briefs-m01")
		await launch_row(0);assert(g.current_id=="m01")
		cell(Vector2i(4,4),KEY_1)
		clock_until("M01 opening",func():return g.sim.revealed.has(g.sim.base),80.)
		await checkpoint("04-m01-breach-save")
	elif phase=="d":
		await reopen("m01");assert(g.completed.size()==2 and g.sim.revealed.has(g.sim.base))
		for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3)]:
			assert(g.sim.revealed.has(c));cell(c,KEY_1)
		cell(Vector2i(11,2),KEY_1)
		clock_until("M01 eastern chamber",func():return g.sim.revealed.has(Vector2i(15,2)),190.)
		for c in [Vector2i(15,2),Vector2i(16,5),Vector2i(18,3)]:
			assert(g.sim.revealed.has(c));cell(c,KEY_1)
		clock_until("M01 honest unlock",func():return g.sim.finished and g.completed.has("m01"),510.)

		await report_list();assert(g.completed.has("m01") and g.menu._page=="mission")
		assert(root.gui_get_focus_owner()==g.menu._rows[1])
		await mark("05-earned-m02-brief")
		await launch_row(1)
		cell(g.sim.base,KEY_7)
		assert(g.sim.structures[g.sim.base].level==2)
		cell(ROAD,KEY_2);clock_until("connected first road",func():return g.sim.roads.get(ROAD,false),100.)
		# Follow the optional, visible gate route rather than knowledge of a hidden mineral cell.
		cell(GATE,KEY_1)
		clock_until("drill",func():return g.sim.workers.any(func(w):return w.target==GATE and w.state=="digging" and w.progress>.30),125.)
		await shot("02-drilling")
		clock_until("new chamber",func():return g.sim.revealed.has(POOL),55.)
		assert(g.sim.piles[POOL].ore==12 and g.sim.piles[POOL].crystal==2)
		await shot("03-breach")
		cell(POOL,KEY_G)
		cell(PAD,KEY_4)
		clock_until("pad",func():return g.sim.structures.has(PAD),165.)
		# The pad is connected but initially lacks a generating station. Don't call this a cut cable.
		key(KEY_1)
		var pad_point:=screen_cell(PAD);var move:=InputEventMouseMotion.new();move.position=pad_point;root.push_input(move,true);g._process(0.)
		print("M02_CONNECTIVITY_LABEL connected=",g.sim._connected.has(PAD)," pow=",g.sim.structures[PAD].powered," label=",g.world._field_tip.text)
		assert(g.sim._connected.has(PAD) and not g.sim.structures[PAD].powered)
		assert(g.world._field_tip.visible and "В сети, нет питания" in g.world._field_tip.text)
		await shot("03b-pad-waiting-for-power")
		assert(build_and_haul,"Paid build and selected mineral haul should both progress")
		cell(PAD,KEY_7);assert(g.sim.structures[PAD].level==2)
		ROAD2=visible_site("road",ROAD2);assert(ROAD2!=Vector2i(-1,-1));cell(ROAD2,KEY_2);assert(g.sim.construction_sites.has(ROAD2))
		clock_until("network by pad",func():return g.sim.roads.get(ROAD2,false),120.)
		clock_until("mineral stock",func():return g.sim.crystals>=2 and g.sim.ore>=12,600.)
		await shot("04-stock")
		PLANT=visible_site("power_station",PLANT);assert(PLANT!=Vector2i(-1,-1));cell(PLANT,KEY_3);assert(g.sim.construction_sites.has(PLANT))
		clock_until("physical supplies to station",func():return g.sim.workers.any(func(w):return w.state=="supply_deliver" and w.supply_site==PLANT and w.cargo=="ore"),180.)
		await shot("05-build")

		await checkpoint("06-m02-physical-station-supply")
	elif phase=="e":
		await reopen("m02")
		assert(g.completed.size()==3 and g.sim.construction_sites.size()==1)
		PLANT=g.sim.construction_sites.keys()[0]
		assert(g.sim.construction_sites[PLANT].kind=="power_station" and g.sim.workers.any(func(w):return w.state=="supply_deliver" and w.supply_site==PLANT and w.cargo=="ore"))
		clock_until("M02 powered victory",func():return g.sim.finished and g.sim.structures[PLANT].powered,180.)
		for i in 75:g._process(1./30.)
		assert(g.hud._victory.visible and g.completed.size()==4)
		await mark("07-m02-victory")
	elif phase=="f":
		assert(g.completed.size()==4)
		for mission in ["t01","t02","m01","m02"]:assert(g.completed.has(mission))
		assert("уже пройдена" in g.menu._checkpoint_label.text)
		await mark("08-relaunched-four-complete")
		click_text(g.menu._content,"К следующей вылазке");await process_frame
		assert(g.menu.visible and g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[2])
		key(KEY_ESCAPE);await process_frame;await reopen("m02")
		assert(g.completed.size()==4 and g.sim.construction_sites.size()==1)
		await mark("09-direct-continue-earlier-site")
	else:
		push_error("Expected phases a-f");quit(2);return
	print("NEWCOMER_PHASE_OK ",phase);g.queue_free();await process_frame;await process_frame;quit()

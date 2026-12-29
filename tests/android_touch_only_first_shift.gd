extends SceneTree
## Touch-only driver. All gameplay changes go through native screen events on
## visible controls or projected scene pixels; manual frame clock is test-only.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g:Node
var w:Node
var frame:=0
var checks:=0
func _initialize()->void:call_deferred("go")
func check(ok:bool,desc:String)->void:
	if not ok:
		push_error(desc);quit(1);return
	checks+=1
func tap_at(p:Vector2)->void:
	for down in [true,false]:
		var e=InputEventScreenTouch.new();e.position=p;e.index=0;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
	g._process(0.)
func tap(b:Control)->void:
	assert(is_instance_valid(b) and b.is_visible_in_tree() and root.get_visible_rect().encloses(b.get_global_rect()),"not reachable: "+str(b))
	if b is Button:assert(not b.disabled,"disabled button: "+b.text)
	await tap_at(b.get_global_rect().get_center())
func wait_for(phase:String,done:Callable,seconds:float)->void:
	var start:=frame
	while not done.call() and frame-start<ceili(seconds*30) and not g.sim.failed:
		g._process(1./30.);frame+=1
	check(done.call(),"stage failed: "+phase+" / "+str(g.sim.message))
	print("TOUCH_PHASE ",phase," tick=",g.sim.elapsed_ticks," ore=",g.sim.ore," EC=",g.sim.crystals)
func named(parent:Node,caption:String)->Button:
	for c in parent.get_children():
		if c is Button and c.text==caption:return c
	return null
func launch_lesson(index:int)->void:
	if g.menu._page!="training":
		if g.menu._page!="home":await tap(named(g.menu._content,"Назад"))
		await tap(named(g.menu._content,"Обучение"))
	check(g.menu._page=="training","actual training menu")
	await tap(g.menu._rows[index])
	var launch:Button=g.menu._rows[index].get_node(g.menu._rows[index].focus_neighbor_right)
	await tap(launch)
	check(g.current_id=="t0"+str(index+1) and w.visible,"actual lesson launch")
func mode(id:String)->void:
	var b:Button=g.hud._tools[id][0]
	for step in 4:
		if b.is_visible_in_tree():break
		var target:String=g.hud._tool_page_for_mode(id)
		var nav:Button=g.hud._page_buttons[target]
		if nav.is_visible_in_tree():await tap(nav)
		elif target in ["vehicles_quick","vehicles_heavy"] and g.hud._page_buttons["vehicles"].is_visible_in_tree():await tap(g.hud._page_buttons["vehicles"])
		else:await tap(g.hud._page_buttons["mine"])
	await tap(b)
	check(g.mode==id,"GUI mode selection "+id)
func screen_cell(c:Vector2i)->Vector2:
	for lift in [1.50,.9,.45,.2,.04]:
		for z in [0.,.26,-.26]:
			for x in [0.,.26,-.26]:
				var p:Vector2=w.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
				if w._touch_pointer_blocked(p) or not root.get_visible_rect().has_point(p):continue
				if w._pick(p)!=c or w._pick_miner(p,w._pick_distance_sq)>=0:continue
				return p
	return Vector2.INF
func find_cell(c:Vector2i)->Vector2:
	var at:=screen_cell(c)
	for i in 30:
		if at.is_finite():break
		await tap(g.hud._touch_keys["touch_rotate_l"]);at=screen_cell(c)
	assert(at.is_finite(),"No unobscured pixel for "+str(c))
	return at
func cell(c:Vector2i,id:String)->void:
	await mode(id)
	var p:=await find_cell(c)
	var hit:=[false];var watch:=func(clicked):hit[0]=clicked==c
	w.tile_pressed.connect(watch);await tap_at(p);w.tile_pressed.disconnect(watch)
	check(hit[0],"actual map touch reached "+str(c)+" in mode "+id)
	print("TOUCH_CELL ",c," mode=",g.mode," message=",g.sim.message)
func select_worker(index:int=0)->void:
	await mode("dig")
	for turn in 30:
		var center:Vector2=w.cam.unproject_position(w.miners[index].global_position+Vector3.UP*.38)
		for y in range(-24,25,4):
			for x in range(-20,21,4):
				var p:=center+Vector2(x,y)
				if w._touch_pointer_blocked(p) or not root.get_visible_rect().has_point(p):continue
				w._pick(p)
				if w._pick_miner(p,w._pick_distance_sq)!=index:continue
				await tap_at(p)
				if g._selected_miner==index:return
		await tap(g.hud._touch_keys["touch_rotate_l"])
	assert(false,"No unobscured worker pixel")
func take_tool(tool:String)->void:
	await select_worker();await tap(g.hud._miner_buttons[tool][0]);check(g.sim.workers[0].get("tool_pending","")==tool,"actual tool order "+tool)
	wait_for("warehouse pickup "+tool,func():return tool in g.sim.workers[0].get("tools",[]),30.)
func go()->void:
	root.size=Vector2i(960,540) if "--narrow" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	if "--narrow" in OS.get_cmdline_user_args():root.set_meta("deep_shift_test_safe_rect",Rect2(32,16,908,504))
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false);w=g.world;g._process(0.)
	if "--cold-t03" in OS.get_cmdline_user_args():
		var slot=preload("res://game/mission_save.gd").read_slot()
		check(slot.mission_id=="t03" and not slot.state.finished,"real T03 checkpoint in new process")
		await tap(g.menu._continue_button)
		check(g.current_id=="t03" and not g.sim.finished and g.sim.elapsed_ticks==slot.state.elapsed_ticks and g.sim.ore==slot.state.ore and g.sim.crystals==slot.state.crystals and g.sim.structures==slot.state.structures,"cold Continue exact tick/stock/structures")
		await cell(Vector2i(5,3),"upgrade");wait_for("cold T03 final upgrade",func():return g.sim.finished,35.)
		print("ANDROID_TOUCH_ONLY_COLD_T03_OK checks=",checks);quit();return
	if "--campaign" in OS.get_cmdline_user_args():
		await first_campaign();return
	if "--t04" in OS.get_cmdline_user_args():
		check(g.completed.has("t03"),"earned T04 before launch")
		await lesson_four();return
	check(g.completed.is_empty(),"new profile")
	await launch_lesson(0)
	await select_worker();await tap(g.hud._touch_keys["touch_move"]);check(w.touch_mode=="move","move armed")
	await tap_at(await find_cell(Vector2i(6,2)));check(g.sim.workers[0].state=="direct_move" and not g.sim.move_goal_reached,"real rally started")
	wait_for("rally physically reached",func():return g.sim.move_goal_reached,30.)
	await cell(Vector2i(4,1),"dig")
	wait_for("T01 mined and delivered",func():return g.sim.finished and g.sim.delivered_crystals==1,45.)
	await tap(g.hud._report_menu);await launch_lesson(1)
	await cell(Vector2i(4,2),"dig")
	for i in 45:g._process(1./30.)
	check(g.sim.cells[Vector2i(4,2)]=="wall" and not "drill" in g.sim.workers[0].get("tools",[]),"strict tools no shortcut")
	await take_tool("drill")
	if not g.sim.queued.has(Vector2i(4,2)):await cell(Vector2i(4,2),"dig")
	wait_for("T02 drilled rock becomes rubble",func():return g.sim.cells[Vector2i(4,2)]=="rubble",40.)
	await take_tool("shovel");await cell(Vector2i(4,2),"dig")
	wait_for("T02 rubble cleared",func():return g.sim.cells[Vector2i(4,2)]=="floor",35.)
	await take_tool("hammer");await cell(Vector2i(3,3),"reinforce")
	wait_for("T02 wall reinforced",func():return g.sim.reinforced_walls.has(Vector2i(3,3)),40.)
	await cell(Vector2i(5,2),"dig")
	wait_for("T02 three tools and actual crystal",func():return g.sim.finished and g.sim.delivered_crystals==1,75.)
	await tap(g.hud._report_menu);await launch_lesson(2)
	await cell(Vector2i(2,3),"upgrade");await cell(Vector2i(3,3),"road")
	wait_for("T03 physically laid road",func():return g.sim.roads.has(Vector2i(3,3)),45.)
	var before_cancel=[g.sim.ore,g.sim.crystals,g.sim.studs]
	await cell(Vector2i(4,3),"teleport_pad")
	check(g.sim.construction_sites.has(Vector2i(4,3)),"paid construction site exists")
	await cell(Vector2i(4,3),"dig");await tap(g.hud._site_cancel)
	check(not g.sim.construction_sites.has(Vector2i(4,3)) and before_cancel==[g.sim.ore,g.sim.crystals,g.sim.studs],"actual cancel returns exactly reserved materials")
	await cell(Vector2i(4,3),"teleport_pad")
	wait_for("T03 physical pad deliveries",func():return g.sim.structures.has(Vector2i(4,3)),100.)
	check(not g.sim.structures[Vector2i(4,3)].powered,"pad unpowered before station")
	await cell(Vector2i(4,3),"upgrade");await mode("power_station")
	var before_rotate=[g.sim.ore,g.sim.crystals,g.sim.construction_sites.duplicate(true)]
	for step in range(1,6):
		await tap(g.hud._dock_heading_button)
		check(g._power_layout_step==step%5,"actual orientation/footprint cycle "+str(step))
	check(before_rotate==[g.sim.ore,g.sim.crystals,g.sim.construction_sites],"orientation never purchases")
	await cell(Vector2i(5,3),"power_station")
	wait_for("T03 first material delivery",func():return int(g.sim.construction_sites.get(Vector2i(5,3),{}).get("delivered",0))>0,100.)
	wait_for("T03 station powered",func():return g.sim.structures.get(Vector2i(5,3),{}).get("powered",false),240.)
	check(not g.sim.finished,"upgrade still required")
	var before=[g.sim.elapsed_ticks,g.sim.ore,g.sim.crystals,g.sim.structures.duplicate(true)]
	await tap(g.hud._menu);check(g.pause_menu.visible and g.paused,"real pause")
	await tap(g.pause_menu._save);check(not g._valid_slot().is_empty(),"actual save")
	await tap(named(g.pause_menu._save.get_parent(),"Главное меню"));check(g.menu.visible and not g.menu._continue_button.disabled,"actual menu Continue")
	await tap(g.menu._continue_button);check(g.current_id=="t03" and before==[g.sim.elapsed_ticks,g.sim.ore,g.sim.crystals,g.sim.structures],"continue unchanged world")
	await cell(Vector2i(5,3),"upgrade");wait_for("T03 final upgrade",func():return g.sim.finished,35.)
	check(g.completed.has("t01") and g.completed.has("t02") and g.completed.has("t03"),"all first three lessons completed")
	print("ANDROID_TOUCH_ONLY_FIRST_SHIFT_OK checks=",checks," completed=",g.completed);quit()

func select_actor(kind:String,obj)->void:
	await mode("dig")
	var node:Node3D=w.miners[obj] if kind=="worker" else w.parked[obj] if kind=="parked" else w.fleets[obj]
	for rotation in 30:
		var center:Vector2=w.cam.unproject_position(node.global_position+Vector3.UP*.35)
		for y in range(-24,25,4):
			for x in range(-24,25,4):
				var p:=center+Vector2(x,y)
				if w._touch_pointer_blocked(p) or not root.get_visible_rect().has_point(p):continue
				var c:Vector2i=w._pick(p);var dist:float=w._pick_distance_sq
				var driver:int=w._pick_vehicle(p,dist,c)
				var parked:Vector2i=w._pick_parked_vehicle(p,dist,c)
				var miner:int=w._pick_miner(p,dist)
				if (kind=="vehicle" and driver==obj) or (kind=="parked" and driver<0 and parked==obj) or (kind=="worker" and driver<0 and not w.parked.has(parked) and miner==obj):
					await tap_at(p);return
		await tap(g.hud._touch_keys["touch_rotate_l"])
	assert(false,"actor not visible: "+str(obj))
func move_cell(c:Vector2i)->void:
	var p:=await find_cell(c)
	await tap(g.hud._touch_keys["touch_move"])
	check(w.touch_mode=="move","real movement mode")
	await tap_at(p)
func lesson_four()->void:
	await launch_lesson(3)
	var ticks:int=g.sim.elapsed_ticks
	await tap(g.hud._menu);await tap(g.pause_menu._brief_button)
	check(g.paused and g.pause_menu.reading_brief,"real T04 briefing")
	await process_frame;await process_frame
	var bar:VScrollBar=g.pause_menu._brief_text.get_v_scroll_bar()
	var before_scroll:=bar.value
	await tap(g.pause_menu._touch_brief_nav.get_child(1));check(bar.value>before_scroll,"touch next-page advances long briefing")
	await tap(g.pause_menu._touch_brief_nav.get_child(0));check(is_equal_approx(bar.value,before_scroll),"touch previous-page returns")
	await tap(g.pause_menu._resume);check(not g.paused and g.sim.elapsed_ticks==ticks,"briefing returns without simulation advance")
	var PAD:=Vector2i(1,1);var AIR:=Vector2i(2,1);var DOCK:=Vector2i(1,7);var PARK:=Vector2i(13,3)
	for order in [[Vector2i(1,3),"road"],[Vector2i(1,2),"power_station"],[PAD,"teleport_pad"],[AIR,"support_station"]]:await cell(order[0],order[1])
	await cell(AIR,"dig");await tap(g.hud._transport_action)
	wait_for("driver trained",func():return g.sim.workers.any(func(worker):return worker.get("driver",false)),40.)
	check("«Самосвал»" in g.hud._objective.text and "T →" not in g.hud._objective.text,"actual truck objective names touch command")
	await cell(PAD,"vehicle_truck");wait_for("truck ready",func():return g.sim.workers.any(func(worker):return worker.vehicle=="small_truck"),40.)
	for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:await cell(c,"dig")
	wait_for("unclaimed freight",func():return g.sim.piles.size()>=3,50.)
	await tap(g.hud._auto_button);check(g.sim.auto_collect,"truck auto collection enabled by touch")
	wait_for("physical truck load",func():return g.sim.workers.any(func(worker):return worker.vehicle=="small_truck" and not worker.get("cargo_units",{}).is_empty()),65.)
	wait_for("truck delivery",func():return g.sim.truck_delivered>=2,80.)
	check(not g.sim.finished and not g.sim.vehicle_lesson().water,"truck alone not victory")
	wait_for("free crew for dock",func():return g.sim.workers.any(func(worker):return worker.state=="idle" and worker.vehicle==""),40.)
	await cell(DOCK,"dig")
	check("Rapid Rider" in g.hud._status.text and "V →" not in g.hud._status.text,"actual dock hint names touch command")
	await tap(g.hud._transport_action)
	wait_for("sailor trained",func():return g.sim.workers.any(func(worker):return worker.get("sailor",false)),40.)
	await cell(DOCK,"vehicle_rider");wait_for("Rapid Rider launched",func():return g.sim.workers.any(func(worker):return worker.vehicle=="rapid_rider"),40.)
	var rider:int=g.sim.workers.find_custom(func(worker):return worker.vehicle=="rapid_rider")
	await select_actor("vehicle",rider);check(w.selected_vehicle==rider,"real rider selected")
	var Sim=preload("res://game/mine_sim.gd")
	await tap(g.hud._touch_keys["touch_goal"]);await move_cell(Sim.LESSON_WATER_TARGET)
	wait_for("boat far shore",func():return g.sim.vehicle_lesson().water,65.)
	check(g.sim.workers[rider].cell==Sim.LESSON_WATER_TARGET and not g.sim.finished,"physical water objective")
	wait_for("free crew for pilot",func():return g.sim.workers.any(func(worker):return worker.state=="idle" and worker.vehicle==""),40.)
	await cell(PAD,"dig");await tap(g.hud._transport_action)
	wait_for("pilot trained",func():return g.sim.workers.any(func(worker):return worker.get("pilot",false)),45.)
	var pilot:int=g.sim.workers.find_custom(func(worker):return worker.get("pilot",false))
	await select_actor("worker",pilot);check(w.selected_miner==pilot,"real pilot selected")
	await tap(g.hud._touch_keys["touch_goal"]);await select_actor("parked",PARK);await tap(g.hud._parking_action)
	wait_for("aircraft boarded",func():return g.sim.workers[pilot].vehicle=="tunnel_scout",80.)
	await select_actor("vehicle",pilot);check(w.selected_vehicle==pilot,"real aircraft selected")
	await move_cell(Sim.LESSON_LAVA_TARGET)
	wait_for("physical lava crossing",func():return g.sim.vehicle_lesson().lava,35.)
	check(not g.sim.vehicle_lesson().flight and not g.sim.finished,"lava crossing distinct")
	await select_actor("vehicle",pilot);await move_cell(Sim.LESSON_FLIGHT_TARGET)
	wait_for("aircraft landing",func():return g.sim.finished and g.sim.vehicle_lesson().flight,35.)
	check(g.sim.workers[pilot].cell==Sim.LESSON_FLIGHT_TARGET and g.completed.has("t04"),"actual T04 victory")
	print("ANDROID_TOUCH_ONLY_THREE_VEHICLES_OK checks=",checks," truck=",g.sim.truck_delivered," lesson=",g.sim.vehicle_lesson());quit()

func launch_campaign(index:int)->void:
	if g.menu._page!="mission":
		if g.menu._page!="home":await tap(named(g.menu._content,"Назад"))
		await tap(named(g.menu._content,"Кампания"))
	check(g.menu._page=="mission","real campaign menu")
	await tap(g.menu._rows[index])
	await tap(g.menu._rows[index].get_node(g.menu._rows[index].focus_neighbor_right))
	check(g.current_id=="m0"+str(index+1) and w.visible,"real campaign mission launch")
func native_drag(a:Vector2,b:Vector2)->void:
	var e=InputEventScreenTouch.new();e.position=a;e.index=0;e.pressed=true;root.push_input(e,true)
	var d=InputEventScreenDrag.new();d.index=0;d.position=b;d.relative=b-a;root.push_input(d,true)
	e=InputEventScreenTouch.new();e.position=b;e.index=0;e.pressed=false;root.push_input(e,true)
	await process_frame;g._process(0.)
func first_campaign()->void:
	check(not g.completed.has("m01") and not g.completed.has("m02"),"natural campaign unlock")
	await launch_campaign(0)
	await cell(Vector2i(4,4),"dig")
	wait_for("M01 depot discovered",func():return g.sim.revealed.has(g.sim.base),80.)
	for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3),Vector2i(11,2)]:await cell(c,"dig")
	wait_for("M01 eastern cavern",func():return g.sim.revealed.has(Vector2i(15,2)),190.)
	for c in [Vector2i(15,2),Vector2i(16,5),Vector2i(18,3)]:await cell(c,"dig")
	wait_for("M01 actual crystal goal",func():return g.sim.finished and g.completed.has("m01") and g.sim.crystals>=5,510.)
	await tap(g.hud._report_menu);await launch_campaign(1)
	await mode("dig")
	var box:=Rect2(w.cam.unproject_position(w.miners[0].position+Vector3.UP*.3),Vector2.ZERO)
	for i in range(1,g.sim.workers.size()):box=box.expand(w.cam.unproject_position(w.miners[i].position+Vector3.UP*.3))
	var a:=box.position-Vector2(12,12);var b:=box.end+Vector2(17,17)
	check(not w._touch_pointer_blocked(a) and not w._touch_pointer_blocked(b),"unobscured group rectangle")
	await tap(g.hud._touch_group);await native_drag(a,b);check(w.crew_box_indices.size()>=2,"actual touch group selected")
	await move_cell(Vector2i(5,4));check(g.sim.workers.filter(func(worker):return worker.state=="direct_move" and worker.target==Vector2i(5,4)).size()>=2,"real group order issued")
	wait_for("group reached waypoint",func():return g.sim.workers.filter(func(worker):return worker.cell==Vector2i(5,4)).size()>=1,25.)
	await cell(g.sim.base,"upgrade");await cell(Vector2i(1,4),"road")
	wait_for("M02 first road",func():return g.sim.roads.get(Vector2i(1,4),false),100.)
	await cell(Campaign.PATH_TO_POWER_GATE,"dig")
	wait_for("M02 new chamber",func():return g.sim.revealed.has(Campaign.PATH_TO_POWER_RESERVE),150.)
	await cell(Campaign.PATH_TO_POWER_RESERVE,"collect")
	await cell(Vector2i(1,3),"teleport_pad")
	wait_for("M02 pad built",func():return g.sim.structures.has(Vector2i(1,3)),165.)
	await cell(Vector2i(1,3),"upgrade")
	await cell(Vector2i(2,5),"road")
	wait_for("M02 second road",func():return g.sim.roads.get(Vector2i(2,5),false),120.)
	wait_for("M02 mineral stock",func():return g.sim.crystals>=2 and g.sim.ore>=12,600.)
	await cell(Vector2i(2,6),"power_station")
	wait_for("M02 actual powered station",func():return g.sim.finished and g.sim.structures.get(Vector2i(2,6),{}).get("powered",false),250.)
	check(g.completed.has("m02"),"M02 victory unlock")
	for i in 75:g._process(1./30.)
	check(g.hud._victory.visible,"actual victory report after arrival")
	print("ANDROID_TOUCH_ONLY_M01_M02_OK checks=",checks," completed=",g.completed);quit()

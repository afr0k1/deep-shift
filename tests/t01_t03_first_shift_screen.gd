extends "support/screen_player.gd"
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
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	baseline=args.has("baseline");captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	if args.has("--t03-only"):
		assert("m25" in g.completed and "t01" in g.completed and "t02" in g.completed and not "t03" in g.completed)
		await third_lesson();return
	assert(g.completed.is_empty())
	await open_training(0)
	hint("ЛКМ");await shot("01-first-selection")
	select_worker();g._process(0.);hint("ПКМ")
	var dest:=screen_cell(Vector2i(6,2));assert(dest.is_finite())
	btn(MOUSE_BUTTON_RIGHT,dest,true);btn(MOUSE_BUTTON_RIGHT,dest,false);g._process(0.)
	assert(g.sim.workers[0].state=="direct_move" and not g.sim.move_goal_reached);hint("идёт")
	clock_until("rally physically reached",func():return g.sim.move_goal_reached,30.);assert(not g.sim.finished)
	hint("жилу");cell(Vector2i(4,1),KEY_1)
	clock_until("physical crystal delivery",func():return g.sim.finished and g.sim.delivered_crystals==1,45.)
	await shot("02-rally-and-haul")
	input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
	await open_training(1)
	hint("Бур");cell(Vector2i(4,2),KEY_1)
	for i in 45:g._process(1./30.)
	assert(g.sim.cells[Vector2i(4,2)]=="wall" and not "drill" in g.sim.workers[0].get("tools",[]))
	await take_tool("drill")
	if not g.sim.queued.has(Vector2i(4,2)):cell(Vector2i(4,2),KEY_1)
	clock_until("drilled rock becomes a physical pile",func():return g.sim.cells[Vector2i(4,2)]=="rubble",40.)
	hint("Лопата");await shot("03-open-passage")
	await take_tool("shovel");cell(Vector2i(4,2),KEY_1)
	clock_until("pile cleared",func():return g.sim.cells[Vector2i(4,2)]=="floor",35.)
	await take_tool("hammer")
	cell(Vector2i(3,3),KEY_H)
	clock_until("reinforced wall",func():return g.sim.reinforced_walls.has(Vector2i(3,3)),40.)
	cell(Vector2i(5,2),KEY_1)
	clock_until("three tools and actual crystal",func():return g.sim.finished and g.sim.delivered_crystals==1,75.)
	await shot("04-tools-result")
	input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
	await third_lesson()

func third_lesson():
	await open_training(2)
	hint("7");await shot("05-new-building-order")
	cell(Vector2i(2,3),KEY_7);g._process(0.);hint("энергопуть")
	cell(Vector2i(3,3),KEY_2);g._process(0.)
	clock_until("first power path",func():return g.sim.roads.has(Vector2i(3,3)),45.)
	hint("телеплощад");cell(Vector2i(4,3),KEY_4)
	clock_until("real pad deliveries",func():return g.sim.structures.has(Vector2i(4,3)),100.)
	assert(not g.sim.structures[Vector2i(4,3)].powered);hint("7")
	cell(Vector2i(4,3),KEY_7);g._process(0.);hint("электростанц")
	cell(Vector2i(5,3),KEY_3)
	clock_until("first real load is at the foundation",func():return int(g.sim.construction_sites.get(Vector2i(5,3),{}).get("delivered",0))>0,100.)
	hint("груз");await shot("06-supplies")
	clock_until("powered station",func():return g.sim.structures.get(Vector2i(5,3),{}).get("powered",false),240.)
	assert(not g.sim.finished);hint("Улучшите электростанцию")
	var before:Array=[g.sim.elapsed_ticks,g.sim.ore,g.sim.crystals,g.sim.structures.duplicate(true)]
	key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
	input_click(g.pause_menu._save.get_global_rect().get_center())
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu.visible and not g.menu._continue_button.disabled)
	input_click(g.menu._continue_button.get_global_rect().get_center())
	g.set_process(false);g._process(0.)
	assert(g.current_id=="t03" and before==[g.sim.elapsed_ticks,g.sim.ore,g.sim.crystals,g.sim.structures])
	assert(not g.hud._victory.visible and not g.sim.finished);hint("Улучшите электростанцию")
	cell(Vector2i(5,3),KEY_7);clock_until("final upgrade",func():return g.sim.finished,35.)
	g._process(0.)
	assert(g.hud._victory.visible and g.hud._report_heading.text=="Задача выполнена")
	hint("Электростанция улучшена.")
	print("T03_ORDINARY_CONTINUE_AND_FINAL_REPORT_OK ",label_now())
	assert(g.completed.has("t01") and g.completed.has("t02") and g.completed.has("t03"))
	print("FIRST_THREE_TUTORIALS_SCREEN_OK ",DisplayServer.get_name()," completed=",g.completed);await shot("07-build-result");quit()

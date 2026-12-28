extends "res://tests/campaign_field_belt_frontend_test.gd"
var id:=0
func select(i:int):
	# A four-pixel centreline can fall behind the current 3D terrain. Use
	# the same real mouse-pick search/ordinary orbit as other miner orders.
	assert(select_worker(i) and g._selected_miner==i)
	g._process(0.)
func field_click(c:Vector2i,code:Key):
	g.world.focus_cell(c,8.,-.7)
	g.world.render(g.sim,0.)
	cell(c,code)
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(15);g.set_process(false);g._process(0.)
	assert(g.sim.food_enabled and g.sim.food_seconds==210)
	select(id);assert(g.hud._food_label.text=="Еда 100%")
	for i in 200:g._process(.2)
	select(id);assert(g.hud._food_action.is_visible_in_tree() and g.hud._food_action.disabled)
	print("NO_STATION ",g.hud._food_label.text," button=",g.hud._food_action.text," tooltip=",g.hud._food_action.tooltip_text)
	await shot("m16-low-no-station")
	assert(g.hud._food_action.text=="Нет станции")
	field_click(Vector2i(2,8),KEY_3);field_click(Vector2i(2,8),KEY_1)
	var button:Button=g.hud._energy_action;assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());clock_until("supply active",func():return g.sim.structures[Vector2i(2,8)].powered,25.)
	field_click(Vector2i(2,7),KEY_5);field_click(Vector2i(2,7),KEY_1)
	var switcher:Button=g.hud._power_action;assert(switcher.is_visible_in_tree() and not switcher.disabled)
	input_click(switcher.get_global_rect().get_center());g._process(0.)
	select(id);assert(g.hud._food_action.disabled and g.hud._food_action.text=="Нет питания")
	print("UNPOWERED ",g.hud._food_action.text," ",g.hud._food_action.tooltip_text)
	await shot("m16-station-without-power")
	field_click(Vector2i(2,7),KEY_1);input_click(switcher.get_global_rect().get_center());g._process(0.)
	select(id);assert(not g.hud._food_action.disabled)
	var other=1;var other_food:float=g.sim.workers[other].nutrition
	var start:Vector2i=g.sim.workers[id].cell
	input_click(g.hud._food_action.get_global_rect().get_center());g._process(0.)
	assert(g.sim.workers[id].state=="feeding")
	clock_until("true bite by station",func():return g.sim.workers[id].state=="feeding" and g.sim.workers[id].progress>.15,30.)
	assert(g.world.miners[id].get_node("Meal").visible and (g.sim.workers[id].cell-Vector2i(2,7)).length_squared()==1)
	assert(g.sim.workers[other].state!="feeding" and g.sim.workers[other].nutrition<=other_food)
	assert(g.hud._food_action.text=="Обедает" and g.hud._status.text.contains("ест на станции"))
	await shot("m16-physical-meal")
	key(KEY_F2);g.world.render(g.sim,0.0);assert(g.world.camera_worker==id and g.world.view_mode=="shoulder")
	await shot("m16-meal-shoulder")
	key(KEY_F1);g.world.render(g.sim,0.0)
	var saved=g.sim.workers[id].duplicate(true)
	key(KEY_F5);key(KEY_ESCAPE);await process_frame;assert(g.pause_menu.visible)
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame;assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
	assert(g.current_id=="m16" and g.sim.workers[id].state=="feeding" and g.sim.workers[id].progress==saved.progress)
	g.set_process(false);clock_until("finished meal",func():return g.sim.workers[id].nutrition>=.995,10.)
	select(id);assert(g.hud._food_label.text=="Еда 100%" and not g.world.miners[id].get_node("Meal").visible)
	# A personal order, not a general pending job any of six miners could take.
	var goal:=Vector2i(3,4)
	var p:=screen_cell(Vector2i(3,5));assert(p.is_finite())
	for down in [true,false]:
		var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_RIGHT;ev.position=p;ev.pressed=down;root.push_input(ev,true)
	clock_until("worker at drill approach",func():return g.sim.workers[id].cell==Vector2i(3,5) and g.sim.workers[id].state=="idle",20.)
	field_click(goal,KEY_1)
	print("WORK ",g.sim.workers[id].state," ",g.sim.workers[id].target," ",g.sim.message)
	clock_until("same miner drills",func():return g.sim.workers[id].state=="digging" and g.sim.workers[id].target==goal and g.sim.workers[id].progress>.25,40.)
	assert(g.sim.workers[other].nutrition<.9)
	print("M16_MEAL_UI_OK selected=",id," start=",start," bay=",saved.cell," continued_progress=",saved.progress," other=",g.sim.workers[other].nutrition)
	g.queue_free();await process_frame;await process_frame;quit()

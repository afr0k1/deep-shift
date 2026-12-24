extends "support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	var training_button:Button
	for node in g.menu._content.get_children():
		if node is Button and node.text=="Обучение":training_button=node
	assert(training_button!=null)
	input_click(training_button.get_global_rect().get_center());await process_frame
	assert(g.menu._page=="training")
	input_click(g.menu._rows[0].get_global_rect().get_center());await process_frame
	var start:Button=g.menu._rows[0].get_node(g.menu._rows[0].focus_neighbor_right)
	input_click(start.get_global_rect().get_center());await process_frame
	assert(g.current_id=="t01")
	var miner:Node3D=g.world.miners[0]
	input_click(g.world.cam.unproject_position(miner.position+Vector3(0,.41,0)))
	assert(g._selected_miner==0)
	var target:=screen_cell(Vector2i(6,2));assert(target.is_finite())
	for down in [true,false]:
		var click:=InputEventMouseButton.new();click.button_index=MOUSE_BUTTON_RIGHT;click.position=target;click.pressed=down;root.push_input(click,true)
	clock_until("T01 movement",func():return g.sim.move_goal_reached,80.)
	cell(Vector2i(4,1),KEY_1)
	clock_until("T01 win",func():return g.sim.finished and g.completed.has("t01"),80.)
	assert(g.hud._victory.visible)
	input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
	assert(g.menu.visible and g.menu._page=="training" and root.gui_get_focus_owner()==g.menu._rows[1])
	await shot("T01-to-T02")
	print("TRAINING_REPORT_NAV_OK: actual T01 tutorial victory leads to T02 training list")
	g.queue_free();await process_frame;await process_frame;quit()

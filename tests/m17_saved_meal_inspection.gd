extends "support/screen_player.gd"
# Run with the manual slot made at pickup by m17_m19_standard_camera_routes.gd.
func go():
	root.size=Vector2i(1280,720);captures=true
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m17" and g.sim.monsters.any(func(m):return m.has("lava_meal_remaining")))
	var snap=[g.sim.elapsed_ticks,g.sim.crystals]
	var c:=Vector3(3.,.5,4.)
	for i in 12:
		var wheel=InputEventMouseButton.new();wheel.position=Vector2(640,350);wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.pressed=true;root.push_input(wheel,true)
	for j in 35:
		var p=g.world.cam.unproject_position(c)
		if Rect2(560,260,160,100).has_point(p):break
		if p.x<560:key(KEY_LEFT)
		elif p.x>720:key(KEY_RIGHT)
		elif p.y<260:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	await shot("m17-meal-inspected")
	assert(snap==[g.sim.elapsed_ticks,g.sim.crystals])
	print("M17_INSPECTED_NORMAL_WHEEL: zoom=",g.world.zoom," mouse/arrow inspection only; no time/stock mutation");quit()

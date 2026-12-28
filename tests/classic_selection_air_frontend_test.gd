extends "res://tests/support/screen_player.gd"
## Finite-air ordinary M04; only a fresh disposable QA profile is accepted.
func select_miner(index:int):
	g.world.focus_cell(g.sim.workers[index].cell,8.,-.7);g.world.render(g.sim,0.)
	assert(click_worker_pixel(index))
	g._process(0.);await process_frame

func right_click(c:Vector2i):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var point:=screen_cell(c);assert(point.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down
		root.push_input(e,true)
	g._process(0.);await process_frame

func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds166-air"))
	var cfg:=ConfigFile.new()
	cfg.set_value("campaign","completed",["m01","m02","m03"]);assert(cfg.save("user://campaign.cfg")==OK)
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	assert(not g.graphics.snapshot().classic_selection_hold)
	key(KEY_F10);await process_frame
	input_click(g.graphics_menu._classic_selection_hold.get_global_rect().get_center());await process_frame
	input_click(g.graphics_menu._apply.get_global_rect().get_center());await process_frame
	assert(g.graphics.snapshot().classic_selection_hold)
	input_click(g.graphics_menu._back.get_global_rect().get_center());await process_frame
	await launch_row(3);g.set_process(false);g._process(0.)
	assert(g.current_id=="m04" and g.sim.oxygen_remaining>0.)
	await select_miner(1)
	assert(g.sim.is_classic_worker_held(1))
	await right_click(Vector2i(5,4))
	assert(not g.sim.is_classic_worker_held(1) and g.sim.workers[1].state=="direct_move")
	await select_miner(0)
	assert(g.sim.is_classic_worker_held(0))
	var held:Dictionary=g.sim.workers[0].duplicate(true)
	var other:Vector2=g.sim.workers[1].pos
	var air:float=g.sim.oxygen_remaining;var ticks:int=g.sim.elapsed_ticks
	for i in 60:g._process(1./30.)
	assert(g.sim.is_classic_worker_held(0) and g.sim.workers[0]==held)
	assert(g.sim.workers[1].pos!=other and g.sim.elapsed_ticks-ticks>=30 and g.sim.oxygen_remaining<air)
	print("CLASSIC_AIR_OTHER_TICKS ",[g.sim.elapsed_ticks-ticks,air,g.sim.oxygen_remaining,other,g.sim.workers[1].pos])
	key(KEY_SPACE);assert(g.paused)
	var frozen_air:float=g.sim.oxygen_remaining;var frozen_ticks:int=g.sim.elapsed_ticks
	for i in 60:g._process(1./30.)
	assert(g.sim.oxygen_remaining==frozen_air and g.sim.elapsed_ticks==frozen_ticks and g.sim.workers[0]==held)
	key(KEY_SPACE);assert(not g.paused and g.sim.is_classic_worker_held(0))
	# Normal Escape deselects and opens the pause menu; neither the previous
	# idle order nor the active clock is lost when the menu closes.
	key(KEY_ESCAPE);assert(g.pause_menu.visible and g._selected_miner==-1 and not g.sim.is_classic_worker_held(0))
	key(KEY_ESCAPE);assert(not g.pause_menu.visible)
	for i in 60:g._process(1./30.)
	assert(g.sim.oxygen_remaining<frozen_air)
	# The same preference never freezes explicitly funded physical supply.
	cell(Vector2i(1,3),KEY_3)
	var builder:=-1
	for i in 120:
		g._process(1./30.)
		builder=g.sim.workers.find_custom(func(w):return w.supply_site!=g.sim.NONE)
		if builder>=0:break
	assert(builder>=0)
	await select_miner(builder)
	assert(not g.sim.is_classic_worker_held(builder))
	var build_before:Dictionary=g.sim.workers[builder].duplicate(true)
	for i in 60:g._process(1./30.)
	assert(g.sim.workers[builder]!=build_before)
	print("CLASSIC_AIR_AND_FUNDED_SUPPLY_NATIVE_OK");quit()

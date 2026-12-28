extends SceneTree
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
var game
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var old := "--legacy" in OS.get_cmdline_user_args()
	game.completed = ["m23"]
	if old: game.menu.continue_requested.emit()
	else: game.menu.mission_selected.emit("m25")
	assert(game.current_id=="m25" and game.sim.stored_crystal_goal != old and not game.sim.finished)
	assert(game.sim.goal==50 and game.sim.monster_goal==0 and game.sim.monsters.size()==3)
	game.hud.priority_requested.emit("toggle_auto_collect")
	var before: int = game.sim.crystals + open_crystals()
	for i in 1200:
		tick(1)
		if game.sim.crystals + open_crystals() < before: break
	assert(game.sim.crystals+open_crystals()==before-1 and game.sim.delivered_crystals==0)
	click("power_station",Vector2i(3,9))
	if game.sim.classic_all_rock_stamps():
		for i in 700:
			if game.sim.monsters.all(func(m):return m.cell.y<5 and m.pos.y<5.):break
			tick(1)
		assert(game.sim.monsters.all(func(m):return m.cell.y<5 and m.pos.y<5.))
	for cell in [Vector2i(4,8),Vector2i(4,7),Vector2i(4,6)]: click("road",cell)
	click("energy_fence",Vector2i(4,5))
	game.hud.priority_requested.emit("toggle_auto_collect")
	for cell in [Vector2i(11,14),Vector2i(23,14)]:
		click("dig",cell)
		for i in 500:
			if game.sim.cells[cell] != "wall": break
			tick(1)
		assert(game.sim.cells[cell] in ["floor","rubble"])
		game._update_fog()
	for wave in 12:
		for cell in game.sim.cells:
			if game.sim.cells[cell] in ["crystal","ore"] and not game.sim.queued.has(cell): click("dig",cell)
		for i in 420:
			tick(1)
			if amount(old)>=49: break
		game._update_fog()
		if amount(old)>=49: break
	game._process(0.0)
	assert(amount(old)==49 and not game.sim.finished and not game.hud._victory.visible)
	assert(not game.hud._finale_epilogue.visible and not game.completed.has("m25"))
	for i in 1700:
		if game.sim.finished: break
		tick(1)
	game._process(0.0)
	assert(amount(old)==50 and game.sim.finished and game.hud._victory.visible and game.completed.has("m25"))
	assert(game.hud._finale_epilogue.visible and game.hud._finale_epilogue.text.ends_with("курс домой."))
	if old:
		assert(game.hud._result.text=="Цель по доставке 50 кристаллов выполнена." and game.hud._campaign_finale_stock==-1)
	else:
		assert(game.hud._result.text=="На складе 50 кристаллов." and game.sim.delivered_crystals<50)
	assert(game.hud._report_runtime.text.begins_with("Время") and game.hud._report_survey.text.begins_with("Разведано"))
	var args := OS.get_cmdline_user_args()
	for size in [Vector2i(1024,600),Vector2i(1280,720)]:
		root.size=size
		game.hud.set_ui_scale("compact" if size.x==1024 else "auto")
		if DisplayServer.get_name()!="headless":
			await process_frame
			await RenderingServer.frame_post_draw
		var h = game.hud
		assert(h._victory.size.y==306 and h._report_runtime.position.y==165 and h._report_menu.position.y==202)
		assert(h._finale_epilogue.get_line_count()==2 and h._finale_epilogue.get_visible_line_count()==2)
		for pair in [[h._result,h._finale_epilogue],[h._finale_epilogue,h._report_runtime],[h._report_runtime,h._report_menu]]:
			assert(pair[0].position.y+pair[0].size.y < pair[1].position.y)
		assert(h._report_replay.visible and h._report_menu.visible)
		if not args.is_empty() and args[-1].begins_with("/") and DisplayServer.get_name()!="headless":
			assert(root.get_texture().get_image().save_png(args[-1].path_join("m25-%dx%d.png" % [size.x,size.y]))==OK)
	game.hud._report_menu.pressed.emit()
	assert(game.menu.visible and not game.world.visible and game.completed.has("m25"))
	game.menu.mission_selected.emit("t01")
	assert(not game.hud._finale_epilogue.visible and game.hud._victory.size.y==214)
	assert(game.hud._report_runtime.position.y==121 and game.hud._report_menu.position.y==158)
	click("dig",Vector2i(4,1))
	tick(700)
	click("collect",Vector2i(4,1))
	tick(700)
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(6,2))
	tick(800)
	game._process(0.0)
	assert(game.sim.finished and game.hud._report_heading.text=="Задача выполнена" and not game.hud._finale_epilogue.visible)
	game.hud._report_menu.pressed.emit()
	game.menu.mission_selected.emit("t06")
	assert(game.current_id=="t06" and game.sim.oxygen_remaining>0.)
	for i in 2000:
		if game.sim.failed:break
		tick(1)
	game._process(0.0)
	assert(game.sim.failed and game.sim.oxygen_remaining<=0. and game.hud._report_heading.text=="Воздух закончился" and not game.hud._finale_epilogue.visible)
	assert(game.hud._victory.size.y==214 and game.hud._report_menu.position.y==158)
	print("M25_FINALE_PRESENTATION_OK legacy=",old," stock=",not old,", clear below 50, real success and independent layout")
	quit()
func open_crystals() -> int:
	var total := 0
	for pile in game.sim.piles.values(): total += int(pile.crystal)
	return total
func amount(old:bool) -> int:
	return game.sim.delivered_crystals if old else game.sim.crystals
func tick(n:int) -> void:
	for i in n:
		game.sim.advance(.05)
		if game.sim.finished or game.sim.failed: break
func click(mode:String,cell:Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

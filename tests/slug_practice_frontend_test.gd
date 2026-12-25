extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const ID := Campaign.SLUG_PRACTICE_ID
const Slot := "user://slug_practice.rrs"
const Site := Campaign.SLUG_PRACTICE_SITE
const Plant := Vector2i(4,4)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800,480) if OS.get_environment("RR_TEST_COMPACT") == "1" else Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	if "fx-read" in OS.get_cmdline_user_args():
		await _choose(game,true);game.set_process(false);game._process(0.)
		var prior=game.sim.monsters[0].cell
		assert(game.current_id==ID and game.sim.monsters[0].has("sonic_retreat") and not game.world.has_node("SlugRepellentWave") and game.world._field_impulses.is_empty())
		assert(_to(game,func():return game.sim.finished,3.) and game.sim.monsters[0].cell!=prior and game.sim.monsters_repelled==1)
		print("SONIC_WAVE_COLD_OK: physically repelled slug resumes route and victory; no repeated effect")
		quit();return
	await _choose(game, false)
	game.set_process(false)
	var sim = game.sim
	assert(game.current_id == ID and sim.structures[Plant].powered and not sim.finished)
	var completed: Array = game.completed.duplicate()
	game.hud.select_mode("dig")
	game.world.render(sim,0.02)
	await process_frame
	var miner: Node3D = game.world.miners[0]
	var point: Vector2 = game.world.cam.unproject_position(miner.to_global(Vector3(0,.40,0)))
	_click(point)
	assert(game._selected_miner == 0)
	await _button(game.hud._tools["sonic_repellent"][0])
	_click(game.world.cam.unproject_position(Vector3(Site.x,.035,Site.y)))
	assert(sim.workers[0].state == "sonic_fetch" and sim.workers[0].target == Site, sim.message)
	assert(_to(game, func(): return sim.workers[0].state == "sonic_arming",8.0))
	assert(not sim.finished and not sim.monsters[0].has("sonic_retreat"))
	game.hud.save_requested.emit()
	var slot := Save.read_slot(Slot)
	assert(slot.mission_id == ID and slot.state.workers[0].state == "sonic_arming" and Save.read_slot().is_empty())
	game.hud.menu_requested.emit()
	await _choose(game,true)
	assert(game.current_id == ID and sim.workers[0].state == "sonic_arming" and sim.monsters_repelled == 0)
	assert(_to(game,func(): return sim.monsters[0].has("sonic_retreat"),6.0),sim.message)
	var before: Vector2i = sim.monsters[0].cell
	assert(before != sim.monsters[0].den, "the wave should catch the slug in the corridor")
	assert(not sim.finished and game.world.has_node("SlugRepellentWave"))
	if "fx-clock" in OS.get_cmdline_user_args():
		var wave:MeshInstance3D=game.world.get_node("SlugRepellentWave")
		assert(game.world._field_impulses.size()==1)
		var entry:Dictionary=game.world._field_impulses[0]
		var start:float=entry.start;var alpha:float=entry.alpha
		var tick:int=sim.elapsed_ticks
		sim.advance(4./30.);game._process(0.)
		assert(sim.elapsed_ticks==tick+4 and is_instance_valid(wave))
		var phase:float=(sim.elapsed_active_seconds()-start)/(13./30.)
		assert(absf(wave.scale.x-lerpf(1.,5.5,phase))<.00001 and absf(wave.scale.z-wave.scale.x)<.00001 and absf(wave.material_override.albedo_color.a-alpha*(1.-phase))<.00001)
		var size:=wave.scale;var opacity:float=wave.material_override.albedo_color.a
		game._open_pause_menu()
		await create_timer(.12).timeout;await process_frame
		game._process(0.)
		assert(is_instance_valid(wave) and wave.scale==size and wave.material_override.albedo_color.a==opacity and sim.elapsed_ticks==tick+4)
		game._close_pause_menu()
		game.hud.save_requested.emit();assert(Save.read_slot(Slot).state.monsters[0].has("sonic_retreat"))
		while game.speed<2.:game.hud.time_requested.emit("faster")
		for i in 20:
			if sim.elapsed_active_seconds()>=start+13./30.-.000001 or sim.finished:break
			game._process(1./60.)
		assert(not game.world.has_node("SlugRepellentWave") and game.world._field_impulses.is_empty())
		assert(_to(game,func():return sim.finished,3.) and sim.monsters[0].cell!=before and sim.monsters_repelled==1)
		print("SONIC_WAVE_CLOCK_OK: real device, phase ",phase,", scale ",size,", alpha ",opacity,", frozen on Pause, actual retreat/victory")
		quit();return
	sim.advance(.22)
	game._process(0.0)
	await _capture()
	assert(_to(game,func(): return sim.finished,3.0) and sim.monsters[0].cell != before)
	assert(sim.monsters_repelled == 1 and sim.structures[Plant].powered and game.completed == completed)
	print("SLUG_PRACTICE_FRONTEND_OK: separate menu/slot, real collection and placement, movement required to win")
	quit(0)

func _choose(game, resume: bool) -> void:
	await _button(_find(game.menu, "Обучение"))
	for row in game.menu._rows:
		if row.tooltip_text == Campaign.entry("t08", []).title:
			row.grab_focus()
			await process_frame
			break
	var button := _find(game.menu, "Продолжить практику" if resume else "Практика: отпугиватель слизней")
	assert(button != null and not button.get_global_rect().intersects(_find(game.menu,"Начать вылазку").get_global_rect()))
	await _button(button)

func _to(game, condition: Callable, cap: float) -> bool:
	for i in ceili(cap/.05):
		if condition.call(): return true
		game.sim.advance(.05)
		if i % 4 == 0: game._update_fog()
	return condition.call()

func _find(node: Node, title: String) -> Button:
	if node is Button and node.is_visible_in_tree() and node.text == title:
		return node
	for child in node.get_children():
		var found := _find(child,title)
		if found != null: return found
	return null

func _button(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree() and not button.disabled)
	await process_frame
	_click(button.get_global_transform_with_canvas() * (button.size*.5))
	await process_frame

func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = pos
		click.pressed = down
		root.push_input(click,true)

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[1]) == OK)

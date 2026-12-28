extends SceneTree
# Native test uses stock camera and actual viewport input; headless checks save scope.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Simulation := preload("res://game/mine_sim.gd")
const NORTH := Vector2i(5,3)
const SOUTH := Vector2i(7,5)
const BAY := "user://power_bay.rrs"
const LEGACY := "res://tests/fixtures/pre_power_upgrade_t03_v31.rrs"
const LEGACY_SHA := "04775ce657402214b31d2baf4460cda98e69ede1437f8e87147f86da0a34f3ee"

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	# This test creates a genuine fixture copy and records a practice victory.
	# Refuse any pre-existing user progress rather than overwriting it.
	for path in [Save.SLOT,BAY,"user://campaign.cfg","user://campaign_position.cfg"]:
		if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
			push_error("Use an empty isolated QA profile: "+path)
			quit(1)
			return
	root.size=Vector2i(1280,720)
	if not _test_isolated_save():
		quit(1)
		return
	if not await _test_historical_continue():
		quit(1)
		return
	# Native-window and headless viewport use real engine input; only raster
	# capture is restricted to a native window.
	if not await _test_pointer():
		quit(1)
		return
	quit(0)

func _test_pointer()->bool:
	root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	await _choose_bay(game, false)
	game.set_process(false)
	var sim = game.sim
	assert(game.current_id == Campaign.POWER_PRACTICE_ID and not Campaign.PLAYABLE.has(game.current_id))
	assert(sim.ore == 12 and sim.crystals == 2 and not sim.finished)
	var ordinary = Save.capture(game.current_id,sim)
	assert(ordinary.version == 31 and not ordinary.state.has("experimental_plant_facing"))

	# Order a live miner across the future northern body via normal left/right mouse clicks.
	_camera(game)
	var first: Vector2i = sim.workers[0].cell
	await _capture("stock-opening")
	var candidate := _worker_screen(game, first)
	if candidate == Vector2(-1,-1):
		print("STOCK_OPENING_WORKER_NOT_PICKABLE ", game.world.cam.position)
		return false
	await _click(candidate)
	assert(game.world.selected_miner == 0)
	await _cell_click(game,Vector2i(5,2),MOUSE_BUTTON_RIGHT)
	assert(sim.workers[0].path.has(Vector2i(5,2)))
	sim.advance(0.10)
	var old_path: Array = sim.workers[0].path.duplicate()
	await _build_tool(game)
	_camera(game)
	await _cell_click(game,NORTH)
	assert(sim.construction_sites.is_empty() and sim.ore == 12 and sim.crystals == 2)
	assert(sim.message.contains("дорожке"))
	await _button(game.hud._dock_heading_button)
	assert(game.hud._dock_heading_label.text.ends_with("↓"))
	assert(game.hud._dock_heading_button.focus_mode == Control.FOCUS_ALL)
	_camera(game)
	await _hover(_tile_screen(game,NORTH))
	game.world.update_dock_preview()
	await _capture("rotation")
	await _cell_click(game,NORTH)
	assert(sim.construction_sites.is_empty() and sim.workers[0].path == old_path)
	assert(sim.message.contains("маршрут") and sim.ore == 12)
	# Let the moving miner take a second normal order out of the bay.
	await _mine_tool(game)
	_camera(game)
	var point: Vector2 = sim.workers[0].pos
	await _click(_worker_screen(game, Vector2i(roundi(point.x),roundi(point.y))))
	assert(game.world.selected_miner == 0)
	await _click(_project(game,Vector2i(2,2)),MOUSE_BUTTON_RIGHT)
	assert(_to(game,func(): return sim.workers[0].cell == Vector2i(2,2) and sim.workers[0].path.is_empty(),30.0))
	await _build_tool(game)
	_camera(game)
	await _hover(_tile_screen(game,NORTH))
	game.world.update_dock_preview()
	assert(sim.single_cell_placement_preview(NORTH,"power_station").get("role") == "valid")
	await _capture("valid-footprint")
	await _cell_click(game,NORTH)
	assert(sim.construction_sites[NORTH].plant_facing == Vector2i.DOWN)
	assert(sim._route(sim.base,Vector2i(5,2),false) == null)
	_camera(game)
	await _cell_click(game,NORTH)
	assert(sim.construction_sites.is_empty() and sim.ore == 12 and sim.crystals == 2 and sim._route(sim.base,Vector2i(5,2),false) != null)

	await _button(game.hud._dock_heading_button)
	assert(game.hud._dock_heading_button.has_focus())
	await _key(KEY_ENTER)
	assert(game.hud._dock_heading_label.text.ends_with("↑"))
	_camera(game)
	await _cell_click(game,SOUTH)
	assert(sim.construction_sites[SOUTH].plant_facing == Vector2i.UP)
	assert(sim.ore == 0 and sim.crystals == 0)
	assert(_to(game,func(): return sim.construction_sites.get(SOUTH,{}).get("delivered",0) > 0 and sim.workers.any(func(w): return w.state == "supply_deliver" and w.cell == SOUTH and not w.cargo.is_empty()),110.0))
	await _key(KEY_ESCAPE)
	assert(game.pause_menu.visible)
	await _button(_find(game.pause_menu,"Сохранить миссию"))
	var disk := Save.read_slot(BAY)
	assert(disk.version == 32 and disk.state.construction_sites[SOUTH].plant_facing == Vector2i.UP)
	assert(Save.read_slot().is_empty())
	var completed: Array = game.completed.duplicate()
	await _button(_find(game.pause_menu,"Главное меню"))
	await _choose_bay(game,true)
	assert(game.current_id == Campaign.POWER_PRACTICE_ID and sim.construction_sites[SOUTH].delivered == disk.state.construction_sites[SOUTH].delivered)
	assert(_to(game,func(): return sim.finished,180.0))
	assert(sim.structures[SOUTH].powered and sim.structures[SOUTH].plant_facing == Vector2i.UP)
	assert(game.completed == completed and sim.ore == 0 and sim.crystals == 0)
	_camera(game)
	game.hud.render(sim)
	assert(game.world.buildings[SOUTH].plant)
	await _capture("completed")
	game._process(0.)
	assert(game.completed_practices==[Campaign.POWER_PRACTICE_ID])
	print("POWER_BAY_POINTER_OK: menu, mouse rotation/down+up, moving worker, materials, cancellation, separate v32 Continue, independent earned status")
	game.queue_free()
	await process_frame
	await process_frame
	return true

func _test_isolated_save() -> bool:
	assert(Campaign.catalog([]).size() == 33 and not Campaign.PLAYABLE.has(Campaign.POWER_PRACTICE_ID))
	var ordinary = Simulation.new()
	ordinary.load_mission(Campaign.mission("t03"))
	var old := Save.capture("t03", ordinary)
	assert(old.version == Save.LESSON_AIR_RETURN_VERSION and old.version==55 and old.state.classic_building_return and not old.state.has("experimental_plant_facing"))
	assert(ordinary.classic_building_return() and ordinary.require_building=="upgraded_power_station" and ordinary.collect_piles and ordinary.staged_build)
	var genuine:=Save.read_slot(LEGACY)
	assert(genuine.version==31 and genuine.mission_id=="t03" and genuine.state.require_building=="teleport_pad" and genuine.state.classic_power)
	assert(not genuine.state.has("classic_building_return") and not genuine.state.has("experimental_plant_facing"))
	assert(FileAccess.get_sha256(LEGACY)==LEGACY_SHA)
	assert(Save.restore(ordinary,genuine) and not ordinary.classic_building_return() and ordinary.require_building=="teleport_pad")
	assert(Save.capture("t03",ordinary).version==31)
	assert(ordinary.construction_sites.has(NORTH) and ordinary.construction_sites[NORTH].kind=="power_station")
	assert(not ordinary.construction_sites[NORTH].has("plant_facing"))
	var wrong:=old.duplicate(true)
	wrong.version=31
	assert(not Save.restore(Simulation.new(),wrong))
	assert(Save.restore(ordinary,old) and ordinary.classic_building_return() and Save.capture("t03",ordinary)==old)
	var bay = Simulation.new()
	bay.load_mission(Campaign.mission(Campaign.POWER_PRACTICE_ID))
	assert(Save.capture(Campaign.POWER_PRACTICE_ID, bay).version == 31)
	bay.set_meta(&"experimental_plant_facing", Vector2i.RIGHT)
	bay.action_at(NORTH, "power_station")
	assert(bay.construction_sites.is_empty() and bay.ore == 12 and bay.crystals == 2)
	bay.set_meta(&"experimental_plant_facing", Vector2i.DOWN)
	bay.action_at(NORTH, "power_station")
	assert(bay.construction_sites[NORTH].plant_facing == Vector2i.DOWN)
	assert(bay._route(bay.base, Vector2i(5,2), false) == null)
	var slot := Save.capture(Campaign.POWER_PRACTICE_ID, bay)
	assert(slot.version == 32)
	var loaded = Simulation.new()
	assert(Save.restore(loaded, slot) and loaded.construction_sites[NORTH] == bay.construction_sites[NORTH])
	var invalid := slot.duplicate(true)
	invalid.mission_id = "t03"
	assert(not Save.restore(Simulation.new(), invalid))
	invalid = slot.duplicate(true)
	invalid.version = 31
	assert(not Save.restore(Simulation.new(), invalid))
	assert(Save.restore(ordinary, old) and Save.capture("t03", ordinary) == old)
	bay.action_at(NORTH, "power_station")
	assert(bay.construction_sites.is_empty() and bay.ore == 12 and bay.crystals == 2)
	assert(Save.capture(Campaign.POWER_PRACTICE_ID, bay).version == 31)
	print("POWER_BAY_SCOPE_SAVE_OK current authored T03 v55, genuine historical v31, pristine/cancelled bay v31, oriented bay v32; mislabeled/foreign rejected")
	return true

func _test_historical_continue()->bool:
	assert(not FileAccess.file_exists(Save.SLOT) and not FileAccess.file_exists(BAY))
	var raw:=FileAccess.get_file_as_bytes(LEGACY)
	var out:=FileAccess.open(Save.SLOT,FileAccess.WRITE)
	assert(out!=null)
	out.store_buffer(raw);out.close()
	var game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(game.menu._continue_available)
	await _button(game.menu._continue_button)
	print("LEGACY_CONTINUE ",game.current_id," world=",game.world.visible," classic=",game.sim.classic_power," return=",game.sim.classic_building_return())
	assert(game.current_id=="t03" and game.world.visible and not game.sim.classic_building_return() and game.sim.classic_power)
	assert(game.sim.construction_sites.has(NORTH) and not game.sim.construction_sites[NORTH].has("plant_facing"))
	assert(game.sim.require_building=="teleport_pad" and game.sim.ore==0)
	assert(_to(game,func():return game.sim.finished,220.))
	assert(game.sim.structures[NORTH].level==1 and not game.sim.structures[NORTH].has("plant_facing") and game.sim.structures[Vector2i(4,3)].powered)
	assert(FileAccess.get_file_as_bytes(Save.SLOT)==raw and FileAccess.get_sha256(LEGACY)==LEGACY_SHA)
	assert(Save.capture("t03",game.sim).version==31 and not game.sim.classic_building_return())
	# Old terminal is not overwritten by the fixture test. New authored
	# practice remains independent; this isolated test can remove its copy.
	game.queue_free()
	await process_frame
	await process_frame
	Save.delete_slot()
	print("POWER_BAY_GENUINE_T03_CONTINUE_OK original envelope and layout, physical old plant completion, byte-exact source")
	return true


func _find(node: Node, title: String, prefix := false) -> Button:
	if node is Button and node.is_visible_in_tree() and (node.text.begins_with(title) if prefix else node.text == title):
		return node
	for child in node.get_children():
		var found := _find(child,title,prefix)
		if found != null: return found
	return null

func _choose_bay(game, resume: bool) -> void:
	await _button(_find(game.menu,"Обучение"))
	var row: Button
	for n in game.menu._rows:
		if n.tooltip_text == Campaign.entry("t03",[]).title:
			row = n
			break
	await _button(row)
	var practice := _find(game.menu,"Продолжить практику" if resume else "Практика: электростанция")
	var campaign_start := _find(game.menu,"Начать вылазку")
	assert(practice != null and campaign_start != null and practice != campaign_start)
	await _capture("continue" if resume else "option-entry")
	await _button(practice)

func _build_tool(game) -> void:
	await _button(game.hud._page_buttons["build"])
	await _button(game.hud._tools["power_station"][0])
	assert(game.mode == "power_station" and game.hud._dock_heading_button.is_visible_in_tree())

func _mine_tool(game) -> void:
	await _button(game.hud._page_buttons["mine"])
	await _button(game.hud._tools["dig"][0])

func _button(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree() and not button.disabled)
	await _click(button.get_global_transform_with_canvas() * (button.size * 0.5))

func _capture(suffix: String) -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.size() != 2:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("%s-%s.png" % [args[1],suffix]) == OK)

func _hover(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move,true)
	await process_frame

func _click(pos: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	await _hover(pos)
	for phase in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = index
		click.position = pos
		click.pressed = phase
		root.push_input(click,true)
	await process_frame

func _key(code: Key) -> void:
	for phase in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = phase
		root.push_input(key,true)
		await process_frame

func _camera(game) -> void:
	game.world.render(game.sim,0.02)

func _project(game, cell: Vector2i, height := 0.02) -> Vector2:
	return game.world.cam.unproject_position(Vector3(cell.x,height,cell.y))

func _to(game, condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds / 0.1):
		if condition.call(): return true
		game.sim.advance(0.1)
	return condition.call()


func _worker_screen(game, p: Vector2i) -> Vector2:
	for y in [0.39,0.60,0.72,0.80,0.27]:
		var pixel := _project(game,p,y)
		for dy in [0,-5,5,-10,10]:
			for dx in [0,-5,5,-10,10]:
				var probe := pixel + Vector2(dx,dy)
				game.world._pick(probe)
				if game.world._pick_miner(probe,game.world._pick_distance_sq) == 0:
					return probe
	return Vector2(-1,-1)

func _tile_screen(game,c:Vector2i)->Vector2:
	for lift in [0.04,.2,.45,.9,1.5]:
		for z in [0.,.26,-.26]:
			for x in [0.,.26,-.26]:
				var p:Vector2=game.world.cam.unproject_position(Vector3(c.x+x,lift,c.y+z))
				if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(p):continue
				if game.world._pick(p)!=c:continue
				if game.world._pick_miner(p,game.world._pick_distance_sq)>=0:continue
				return p
	return Vector2.INF
func _cell_click(game,c:Vector2i,index:=MOUSE_BUTTON_LEFT)->void:
	var at:=_tile_screen(game,c)
	for j in 12:
		if at.is_finite():break
		await _key(KEY_Q)
		game.world.render(game.sim,0.)
		at=_tile_screen(game,c)
	assert(at.is_finite(),"No visible target "+str(c))
	await _click(at,index)
	print("BAY_CELL ",c," @",at," mode=",game.mode," message=",game.sim.message)

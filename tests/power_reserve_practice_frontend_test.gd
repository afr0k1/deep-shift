extends SceneTree
# Exercise the exact buttons and tile picks under the stock camera.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const STATION := Vector2i(5,3)
const CRYSTAL := Vector2i(6,4)
const RESERVE_SLOT := "user://power_reserve.rrs"

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		print("POWER_RESERVE_FRONTEND_REQUIRES_NATIVE_WINDOW")
		quit(0)
		return
	root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	await _choose(game, false)
	game.set_process(false)
	var sim = game.sim
	assert(game.current_id == Campaign.POWER_RESERVE_PRACTICE_ID)
	assert(sim.crystals == 2 and sim.ore == 12 and not sim.finished)
	assert(not sim.auto_collect and sim.piles.has(CRYSTAL))
	await _capture("ready")
	await _button(game.hud._page_buttons["build"])
	await _button(game.hud._tools["power_station"][0])
	game.world.render(sim,0.02)
	await _click(_project(game,STATION))
	assert(sim.construction_sites.has(STATION) and sim.crystals == 0)
	assert(game._power_reserve_practice_hint().contains("на стройку"))
	assert(_to(game,func(): return sim.structures.has(STATION),110.0))
	assert(not sim.structures[STATION].powered and not sim.finished)
	await _key(KEY_G)
	assert(game.mode == "collect")
	game._process(0.0)
	assert(game._power_reserve_practice_hint().contains("без питания"))
	_check_contact_state(game,false)
	await _capture("dark")
	await _click(_project(game,CRYSTAL))
	assert(_to(game,func(): return game._power_reserve_practice_hint().contains("в пути"),90.0))
	assert(not sim.structures[STATION].powered and sim.crystals == 0)
	game._process(0.0)
	_check_contact_state(game,false)
	await _capture("carrying")
	await _key(KEY_ESCAPE)
	assert(game.pause_menu.visible)
	await _button(_find(game.pause_menu,"Сохранить миссию"))
	var disk := Save.read_slot(RESERVE_SLOT)
	assert(disk.mission_id == Campaign.POWER_RESERVE_PRACTICE_ID and disk.version == 31)
	assert(Save.read_slot("user://power_bay.rrs").is_empty() and Save.read_slot().is_empty())
	var completed: Array = game.completed.duplicate()
	await _button(_find(game.pause_menu,"Главное меню"))
	await _choose(game,true)
	assert(game.current_id == Campaign.POWER_RESERVE_PRACTICE_ID and sim.crystals == 0)
	assert(not sim.structures[STATION].powered and game._power_reserve_practice_hint().contains("в пути"))
	assert(_to(game,func(): return sim.finished,90.0))
	assert(sim.structures[STATION].powered and sim.crystals == 1 and game.completed == completed)
	# Capture the real committed frame before the existing report obscures
	# the generator. There is no production delay to the report.
	game.world.render(sim,0.02)
	game.light_rig.render(sim,game.world.terrain_revision())
	_check_contact_state(game,true)
	game.world.focus_cell(STATION,4.0,-PI*.24)
	await _capture("live-committed")
	game._process(0.0)
	await _capture("powered")
	print("POWER_RESERVE_NATIVE_OK: independent menu, real construction, dark while carrying, separate v31 save, deposit powers; campaign unchanged")
	quit(0)

func _check_contact_state(game,powered: bool) -> void:
	var model: Node3D = game.world.buildings[STATION].node
	var tower := model.get_node("power_station") as MeshInstance3D
	var feed: StandardMaterial3D = null
	for i in tower.mesh.get_surface_count():
		var material := tower.mesh.surface_get_material(i) as StandardMaterial3D
		if material != null and material.resource_name == "CrystalFeed":
			feed = material
			var points: PackedVector3Array = tower.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			assert(not points.is_empty())
			for p in points:
				assert(p.x < -.14 and p.y < .52, "Crystal feed stays low at the side of the tower.")
	assert(feed != null and feed.emission_enabled == powered)
	var display := model.find_child("ReserveOutputContacts",true,false) as Node3D
	assert(display != null and display.get_child_count() == 4)
	for edge in display.get_children():
		for terminal in [1,2,3]:
			var contact := edge.get_child(terminal) as MeshInstance3D
			assert(contact.material_override.emission_enabled == powered)

func _choose(game, resume: bool) -> void:
	await _button(_find(game.menu,"Обучение"))
	var row: Button = null
	for button in game.menu._rows:
		if button.tooltip_text == Campaign.entry("t03",[]).title:
			row = button
			break
	await _button(row)
	var candidate := _find(game.menu,"Продолжить запас" if resume else "Практика: запас кристаллов")
	var original := _find(game.menu,"Начать вылазку")
	var station := _find(game.menu,"Практика: электростанция")
	assert(candidate != null and original != null and station != null)
	assert(not candidate.get_global_rect().intersects(original.get_global_rect()))
	assert(not candidate.get_global_rect().intersects(station.get_global_rect()))
	await _capture("resume-option" if resume else "start-option")
	await _button(candidate)

func _to(game, condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds / 0.1):
		if condition.call():
			return true
		if game.sim.failed:
			return false
		game.sim.advance(0.1)
	return condition.call()

func _project(game, cell: Vector2i) -> Vector2:
	return game.world.cam.unproject_position(Vector3(cell.x,0.02,cell.y))

func _find(node: Node, title: String, prefix := false) -> Button:
	if node is Button and node.is_visible_in_tree() and (node.text.begins_with(title) if prefix else node.text == title):
		return node
	for child in node.get_children():
		var found := _find(child,title,prefix)
		if found != null: return found
	return null

func _button(button: Button) -> void:
	assert(button != null and button.is_visible_in_tree() and not button.disabled)
	await _click(button.get_global_transform_with_canvas() * (button.size * 0.5))

func _capture(suffix: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("%s-%s.png" % [args[1],suffix]) == OK)

func _hover(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	Input.parse_input_event(move)
	await process_frame

func _click(pos: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	await _hover(pos)
	for phase in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = index
		click.position = pos
		click.pressed = phase
		Input.parse_input_event(click)
		await process_frame

func _key(code: Key) -> void:
	for phase in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = phase
		Input.parse_input_event(key)
		await process_frame

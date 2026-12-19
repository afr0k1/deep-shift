extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800,480)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var hint_changes: Array[String] = []
	game.world.construction_hint_changed.connect(func(reason, _allowed): hint_changes.append(reason))
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	assert(game.current_id == "m18")
	var gap := Vector2i(2,8)
	var support := Vector2i(1,6)
	var refinery := Vector2i(2,9)
	var rear := refinery + Vector2i.DOWN
	_order(game,"dig",gap)
	_tick(game,200)
	_order(game,"road",gap)
	assert(game.sim.structures[support].powered)
	_order(game,"dig",Vector2i(5,8))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:
		_order(game,"dig",c)
	_tick(game,450)
	assert(game.sim.ore >= 30 and game.sim.crystals >= 3)
	# Original full footprint: the front is a road, the centre and rear
	# are two occupied blocks. Right-facing has no usable road after rotating
	# down then left; up-facing points at the restored gap.
	game.hud.select_mode("ore_refinery")
	assert(game._dock_facing == Vector2i.RIGHT)
	for rotation in 2: game.hud._dock_heading_button.pressed.emit()
	assert(game._dock_facing == Vector2i.LEFT)
	_hover(game,"ore_refinery",refinery,"invalid")
	_hint_fits(game,"Поверните вход к дорожке или проложите её.")
	var wrong_stock := Vector2i(game.sim.ore,game.sim.crystals)
	_click(game)
	assert(not game.sim.structures.has(refinery) and Vector2i(game.sim.ore,game.sim.crystals) == wrong_stock)
	assert(game.sim.message.contains("Поверните вход"))
	game.hud._dock_heading_button.pressed.emit()
	assert(game._dock_facing == Vector2i.UP)
	_hover(game,"ore_refinery",refinery,"invalid")
	_hint_fits(game,"Нужна запитанная станция жизнеобеспечения II.")
	var changed := hint_changes.size()
	for repeat in 5:
		game.world.update_dock_preview()
	assert(hint_changes.size() == changed, "same result across frames is not announced again")
	_mouse_away(game)
	assert(game.hud._hint.text.begins_with("Переработчик руды"))
	_hover(game,"ore_refinery",refinery,"invalid")
	game._open_graphics()
	assert(game.hud._hint.text.begins_with("Переработчик руды"))
	game._close_graphics()
	_hover(game,"ore_refinery",refinery,"invalid")
	game.hud.select_mode("dig")
	assert(game.hud._hint.text.begins_with("Бурение"))
	var uncharted := Vector2i(27,2)
	assert(not game.sim.revealed.has(uncharted) and game.sim.single_cell_placement_preview(uncharted,"ore_refinery").is_empty())
	_hover(game,"ore_refinery",refinery,"invalid")
	_click(game)
	assert(not game.sim.structures.has(refinery) and game.sim.message.contains("второго уровня"))
	_order(game,"upgrade",support)
	_order(game,"dig",support)
	assert(game.hud._power_action.visible)
	game.hud._power_action.pressed.emit()
	assert(not game.sim.structures[support].powered and game.sim.roads[gap])
	_hover(game,"ore_refinery",refinery,"invalid")
	_hint_fits(game,"Нужна запитанная станция жизнеобеспечения II.")
	var denied_stock := Vector2i(game.sim.ore,game.sim.crystals)
	_click(game)
	assert(not game.sim.structures.has(refinery) and Vector2i(game.sim.ore,game.sim.crystals)==denied_stock)
	_order(game,"dig",support)
	game.hud._power_action.pressed.emit()
	assert(game.sim.structures[support].powered)
	_hover(game,"ore_refinery",refinery,"valid")
	_hint_fits(game,"Переработчик руды: можно строить.")
	assert(game.hud._preview_allowed)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[-1].ends_with(".png"):
		root.size = Vector2i(1280,720)
		await process_frame
		_hover(game,"ore_refinery",refinery,"valid")
		game.light_rig.render(game.sim,game.world.terrain_revision())
		game.loose_resources.render(game.sim)
		game.hud.render(game.sim)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1]) == OK)
		root.size = Vector2i(800,480)
		await process_frame
		_hover(game,"ore_refinery",refinery,"valid")
	var stock: Vector2i = Vector2i(game.sim.ore,game.sim.crystals)
	_click(game)
	assert(game.sim.structures.get(refinery,{}).get("kind","") == "ore_refinery")
	assert(Vector2i(game.sim.ore,game.sim.crystals) == stock - Vector2i(20,3))
	assert(game.sim.refinery_back_owner(rear)==refinery and game.sim.structures[refinery].powered)
	_hover(game,"ore_refinery",refinery,"invalid")
	_order(game,"dig",rear)
	assert(game._selected_structure == refinery)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.refinery_back_owner(rear)==refinery and game.sim.structures[refinery].powered)
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock-Vector2i(20,3))
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("t08")
	assert(game.current_id == "t08")
	_order(game,"road",Vector2i(4,7))
	var fence := Vector2i(5,7)
	_hover(game,"energy_fence",fence,"invalid")
	_hint_fits(game,"Подключите электростанцию.")
	game._open_pause_menu()
	assert(game.hud._hint.text.begins_with("Энергобарьер"))
	game._close_pause_menu()
	_hover(game,"energy_fence",fence,"invalid")
	_click(game)
	assert(not game.sim.structures.has(fence) and game.sim.message.contains("электростанция"))
	_order(game,"power_station",Vector2i(4,6))
	_hover(game,"energy_fence",fence,"valid")
	_click(game)
	assert(game.sim.ore == 0 and game.sim.structures.get(fence,{}).get("powered",false))
	var second := Vector2i(4,8)
	_hover(game,"energy_fence",second,"invalid")
	_hint_fits(game,"Не хватает руды: 2.")
	_click(game)
	assert(not game.sim.structures.has(second) and game.sim.message.contains("Не хватает ресурсов"))
	assert(game.sim.preview_single_cell_placement(second,"ore_refinery").is_empty(), "disabled build command has no preview")
	assert(game.sim.preview_single_cell_placement(second,"docks").is_empty(), "oriented docks don't enter one-cell rule")
	var preview := preload("res://game/mine_sim.gd").new()
	preview.load_mission({"rows":["B.","W."],"goal":99})
	assert(preview.single_cell_placement_preview(Vector2i(1,0),"power_station").short_reason == "Не хватает руды: 2 · кристаллов: 1.")
	game.hud.menu_requested.emit()
	assert(game.hud._preview_reason.is_empty() and not game.hud._preview_allowed, "campaign menu clears the reason")
	print("ADVANCED_PLACEMENT_FRONTEND_OK m18 refinery and t08 fence prerequisites, funds and real viewport click")
	quit(0)

func _hover(game, mode: String, cell: Vector2i, role: String) -> void:
	game.world.render(game.sim)
	game.hud.select_mode(mode)
	var before := Save.capture(game.current_id,game.sim)
	var message: String = game.sim.message
	game.world.cam.position = Vector3(cell.x,9.0,cell.y+2.0)
	game.world.cam.look_at(Vector3(cell.x,0.0,cell.y))
	var event := InputEventMouseMotion.new()
	event.position = game.world.cam.unproject_position(Vector3(cell.x,0.02,cell.y))
	game.world._unhandled_input(event)
	game.world.update_dock_preview()
	var marks: Dictionary = game.world._dock_preview
	var expected := {}
	if mode == "ore_refinery":
		var facing: Vector2i = game.sim.structures.get(cell,{}).get("refinery_facing",game._dock_facing)
		expected["refinery-main:"+role] = cell
		expected["refinery-press:"+role] = cell-facing
		expected["refinery-entry:"+("land" if role=="valid" else role)] = cell+facing
	else:
		expected[role] = cell
	for key in marks:
		assert(marks[key].visible == expected.has(key), "%s %s unexpected visible state: %s" % [mode,cell,key])
	for key in expected:
		assert(marks.has(key) and marks[key].visible, "missing preview %s" % key)
		assert(Vector2(marks[key].position.x,marks[key].position.z) == Vector2(expected[key]))
	assert(before == Save.capture(game.current_id,game.sim) and message == game.sim.message)

func _mouse_away(game) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(-40,-40)
	game.world._unhandled_input(event)
	game.world.update_dock_preview()

func _hint_fits(game, reason: String) -> void:
	var hint: Label = game.hud._hint
	assert(hint.text == reason, "%s != %s" % [hint.text,reason])
	var font: Font = hint.get_theme_font("font")
	var space := font.get_string_size(hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,hint.get_theme_font_size("font_size")).x
	assert(space <= hint.size.x, "visible reason must not truncate at 800 px")

func _click(game) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = game.world.last_mouse
	game.world._unhandled_input(event)

func _order(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

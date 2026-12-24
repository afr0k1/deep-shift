extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
class ClickProbe extends Node:
	var count := 0
	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			count += 1
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game._show_menu()
	var probe := ClickProbe.new()
	root.add_child(probe)
	for size: Vector2i in [Vector2i(800,480), Vector2i(1920,1080)]:
		root.size = size
		game.menu._list("mission")
		game.menu._detail(Campaign.entry("m02",game.completed),1)
		await process_frame
		await process_frame
		var launch: Button = game.menu._rows[1].get_node(game.menu._rows[1].focus_neighbor_right)
		_click(launch.get_global_rect().get_center())
		assert(game.current_id == "m02" and game.world.visible)
		game.set_process(false)
		await process_frame
		var h = game.hud
		var label: Label = h._status
		var font := label.get_theme_font("font")
		var text_w := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		assert(text_w <= label.size.x and label.text == Campaign.mission("m02").field_intro, "opening goal should fit without waiting for a tooltip")
		assert(label.tooltip_text.replace("\n", " ") == Campaign.mission("m02").briefing, "the full mission briefing remains available on hover")
		assert(label.mouse_filter == Control.MOUSE_FILTER_PASS)
		var tooltip_font := label.get_theme_font("font", "TooltipLabel")
		var tooltip_px := label.get_theme_font_size("font_size", "TooltipLabel")
		for line in label.tooltip_text.split("\n"):
			assert(tooltip_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, tooltip_px).x <= 420.0)
		if DisplayServer.get_name() != "headless":
			var pos := label.get_global_rect().get_center()
			_move(pos)
			await process_frame
			assert(root.gui_get_hovered_control() == label)
			await create_timer(0.75).timeout
			assert(_popups(root) == 1, "hover opens the native tooltip")
			_move(Vector2(size.x - 120, 110))
			await process_frame
			assert(_popups(root) == 0, "pointer exit hides tooltip")
			_move(pos)
			await create_timer(0.75).timeout
			assert(_popups(root) == 1)
			var previous := probe.count
			_click(pos)
			assert(probe.count == previous + 1, "hover help must not eat world input")
		_click(h._menu.get_global_rect().get_center())
		assert(game.pause_menu.visible)
		await process_frame
		_click(game.pause_menu._buttons[3].get_global_rect().get_center())
		assert(game.menu.visible and not game.world.visible)
		await process_frame
		assert(_popups(root) == 0, "mission exit removes old popup")
		print("M02_STATUS_TOOLTIP_FRONTEND_OK ",size)
	quit()
func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = pos
		e.pressed = down
		root.push_input(e)


func _move(pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	root.push_input(e)

func _popups(node: Node) -> int:
	var n := int(node is PopupPanel and node.visible)
	for child in node.get_children(true):
		n += _popups(child)
	return n

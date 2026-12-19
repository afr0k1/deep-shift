extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01","m20","m23"]
	game._show_menu()
	game.menu._map()
	assert(game.menu._page == "map" and game.menu._rows.size() == 25)
	assert(game.menu._rows[0].text == "✓ 01" and game.menu._rows[24].text == "• 25")
	assert(Campaign.entry("m25",game.completed).unlock_ids == ["m23"])
	game.menu._rows[24].pressed.emit()
	var panel: Control = game.menu._brief.get_child(0)
	assert(panel.get_child(1).text == "Rocky Horror" and not panel.get_child(4).disabled)
	panel.get_child(4).pressed.emit()
	assert(game.current_id == "m25" and game.world.visible)
	print("CAMPAIGN_MAP_FRONTEND_OK: 25 interactive nodes, verified branch and native launch")
	quit(0)

extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	assert(Campaign.entry("m01",[]).unlocked and not Campaign.entry("m06",[]).unlocked)
	assert(Campaign.entry("m21",["m18"]).unlock_titles == ["Run The Gauntlet"])
	assert(not Campaign.entry("m21",["m18"]).unlocked and Campaign.entry("m21",["m20"]).unlocked)
	assert(Campaign.entry("m25",["m25"]).unlocked, "completed games can be replayed")
	game.menu.show_campaign(Campaign.catalog(["m24"]), ["m24"])
	game.menu._list("mission")
	game.menu._rows[24].pressed.emit()
	var panel: Control = game.menu._brief.get_child(0)
	assert(panel.get_child(3).text == "Чтобы открыть, пройдите: Back To Basics")
	assert(panel.get_child(4).disabled)
	panel.get_child(4).pressed.emit()
	assert(game.current_id.is_empty() and not game.world.visible)
	game.completed = ["m23"]
	game.menu.show_campaign(Campaign.catalog(game.completed),game.completed)
	game.menu._list("mission")
	game.menu._rows[24].pressed.emit()
	panel = game.menu._brief.get_child(0)
	assert(not panel.get_child(4).disabled and panel.get_child(4).text == "Начать вылазку")
	panel.get_child(4).pressed.emit()
	assert(game.current_id == "m25" and game.world.visible)
	print("CAMPAIGN_UNLOCK_FRONTEND_OK: exact unlock hint, verified one-stage finale path and replay")
	quit(0)

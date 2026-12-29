extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	root.size=Vector2i(1280,720)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("QA_OUT")+"/mobile-menu.png")
	game.completed=Campaign.PLAYABLE.keys()
	for id in ["m02","m18","m25"]:
		game.menu.mission_selected.emit(id)
		for f in 4:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("QA_OUT")+"/mobile-"+id+".png")
		game.hud.menu_requested.emit()
		await process_frame
	print("RASTER_OK")
	quit()

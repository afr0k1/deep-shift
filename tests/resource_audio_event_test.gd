extends SceneTree
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var cues:Array[String]=[]
	game.sim.resource_handled.connect(func(cue,_cell):cues.append(cue))
	game.completed=["m01"]
	game.menu.mission_selected.emit("m02")
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("collect")
	game.world.tile_pressed.emit(Vector2i(4,3))
	assert(cues.is_empty())
	for i in 1000:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
		if cues.has("pickup_ore"):break
	assert(cues.has("pickup_ore") and not cues.has("deposit_ore") and game.sim.ore==30)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	var prior:=cues.size()
	game.menu.continue_requested.emit()
	assert(cues.size()==prior,"restoring does not replay a pickup")
	for i in 1000:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
		if game.sim.ore>30:break
	assert(game.sim.ore>30 and cues.count("deposit_ore")==game.sim.ore-30)
	assert(cues.count("pickup_ore")>=cues.count("deposit_ore"))
	Save.delete_slot()
	print("RESOURCE_AUDIO_EVENT_OK: actual pickups, no restore replay, exactly one delivery cue per actual foot cargo")
	quit()

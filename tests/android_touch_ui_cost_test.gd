extends SceneTree
# Microbenchmark of idle HUD command-state updates alone. Excludes GPU,
# simulation, actual Android scheduler and native drawing.
const Game:=preload("res://game/main.tscn")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var game:=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false)
	var hud=game.hud
	hud.set_touch_actions("tap",false,true)
	var measured:Array[float]=[]
	for repeat in 5:
		var start:=Time.get_ticks_usec()
		for n in 20000:hud.set_touch_actions("tap",false,true)
		measured.append(float(Time.get_ticks_usec()-start)/20000.0)
	measured.sort()
	print("TOUCH_IDLE_COST_US median=",measured[2]," all=",measured)
	quit()

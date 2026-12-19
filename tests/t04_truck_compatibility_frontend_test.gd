extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	var args := OS.get_cmdline_user_args()
	if "--seed-flight" in args:
		game.menu.mission_selected.emit("t04")
		assert(game.current_id=="t04" and game.sim.height==8 and game.sim.parked_vehicles.has(Vector2i(13,3)))
		game.hud.save_requested.emit()
		print("T04 18-WIDE FLIGHT BASELINE CHECKPOINT")
	elif "--seed-old" in args:
		game.menu.mission_selected.emit("t04")
		assert(game.current_id=="t04" and game.sim.width==13)
		game.hud.save_requested.emit()
		print("T04 13-WIDE BASELINE CHECKPOINT")
	else:
		var flight_checkpoint := args.has("--restore-flight")
		var fresh := not args.has("--restore-old") and not flight_checkpoint
		if fresh:
			game.menu.mission_selected.emit("t04")
		else:
			game.menu.continue_requested.emit()
		assert(game.current_id=="t04" and game.sim.width==(18 if fresh or flight_checkpoint else 13) and game.sim.parked_vehicles.is_empty() == not (fresh or flight_checkpoint))
		assert(game.sim.truck_delivery_goal==2 and game.sim.required_vehicle_kind=="small_truck" and not game.sim.finished)
		assert(game.hud._objective.text.contains("2 ресурса"))
		assert(game.sim.get_training_rider_dock()==(Vector2i(1,7) if fresh else game.sim.NONE))
		if flight_checkpoint: assert(game.sim.height==8 and not game.sim.structures.has(Vector2i(1,7)))
		for entry in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:
			act(game,entry[0],entry[1])
		act(game,"dig",Vector2i(2,1))
		game.hud._transport_action.pressed.emit()
		step(game,130)
		act(game,"vehicle_truck",Vector2i(1,1))
		step(game,140)
		game.hud.priority_requested.emit("prioritize_haul")
		for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]: act(game,"dig",c)
		step(game,210)
		game.hud.priority_requested.emit("toggle_auto_collect")
		var ticks := step(game,1100)
		game._process(0.0)
		assert(game.sim.truck_delivered >= 2 and game.sim.finished==not fresh)
		print("T04_TRUCK_ONLY_OK ","new layout" if fresh else "resumed old layout"," post haul enabled seconds=",ticks*0.05)
	quit(0)

func act(game,mode:String,cell:Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func step(game,count:int) -> int:
	for i in count:
		game.sim.advance(.05)
		if game.sim.finished: return i+1
	return count

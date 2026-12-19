extends SceneTree
# Ordinary native M07 construction and a genuine land-vehicle order.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var game
const PAD:=Vector2i(4,11)
func _initialize()->void:call_deferred("_test")
func _test()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys();game.menu.mission_selected.emit("m07")
	act("power_station",Vector2i(3,11));act("teleport_pad",PAD)
	act("vehicle",PAD)
	var idx:=-1
	for i in 1500:
		game.sim.advance(.05);game._update_fog()
		idx=game.sim.workers.find_custom(func(w):return w.vehicle=="small_digger")
		if idx>=0:break
	assert(idx>=0,game.sim.message)
	game._process(0.)
	assert(game.world._land_vehicle_arrivals.has(idx))
	var rig:Node3D=game.world.fleets[idx]
	var fx=game.world._land_vehicle_arrivals[idx].node
	var before:=rig.position.y
	assert(before>.15 and fx.band.position.y>.4)
	for i in 6:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05)
	assert(rig.position.y<before and rig.position.y>0 and fx.band.position.y<.8)
	var shown:=rig.position.y;var current:Vector3=fx.band.position
	game.hud.time_requested.emit("pause")
	for i in 7:game._process(.05)
	assert(is_equal_approx(rig.position.y,shown) and fx.band.position==current)
	game.hud.time_requested.emit("pause")
	if DisplayServer.get_name()!="headless":
		game.hud.select_mode("dig");game.world.vehicle_pressed.emit(idx);game._process(0.)
		var center:=Vector3(PAD.x,.4,PAD.y)
		game.world.cam.position=center+Vector3(-1.6,3.8,2.1)
		game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):assert(root.get_texture().get_image().save_png(args[-1])==OK)
	# Issue real movement while the decoration is still active; no delay or
	# persistent chassis offset may interfere with drive or camera contact.
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(idx);game.world.ground_command.emit(Vector2i(2,12))
	assert(game.sim.workers[idx].state=="direct_move")
	game._process(0.)
	assert(not game.world._land_vehicle_arrivals.has(idx) and is_zero_approx(rig.position.y))
	for i in 300:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05)
		if game.sim.workers[idx].state=="idle" and game.sim.workers[idx].cell==Vector2i(2,12):break
	assert(game.sim.workers[idx].cell==Vector2i(2,12))
	assert(game.world._land_vehicle_arrivals.is_empty() and is_zero_approx(rig.position.y))
	print("LAND_VEHICLE_ARRIVAL_OK actual M07 Small Digger, controlled pose sweep, pause, immediate real move cancels cleanly")
	quit(0)
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)

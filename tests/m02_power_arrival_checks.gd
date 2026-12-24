extends RefCounted
## Called by the full ordinary campaign playthrough after its winning build tick.
static func verify(game,plant:Vector2i,args:PackedStringArray)->void:
	var tree:SceneTree=game.get_tree()
	var out:=OS.get_environment("DEEP_SHIFT_ARRIVAL_FRAMES")
	var snapshot:=[game.sim.ore,game.sim.crystals,game.sim.elapsed_ticks,game.sim.structures.duplicate(true),game.sim.roads.duplicate(true)]
	assert(game.sim.finished and game.sim.structures[plant].powered and game.completed.has("m02"))
	assert(game._power_arrival.active() and not game.hud._victory.visible)
	var camera:Transform3D=game.world.cam.global_transform
	await frame(tree,out,"start")
	game._time_action("pause");game._process(.8)
	assert(is_zero_approx(game._power_arrival.elapsed) and not game.hud._victory.visible)
	game._time_action("pause")
	for i in 15:game._process(1./30.)
	assert(is_equal_approx(game._power_arrival.elapsed,.5))
	if game._power_arrival.field==null:
		var model:Node3D=game._power_arrival.assembly
		assert(model.visible and model.find_child("Coil",true,false).visible and not model.find_child("Crown",true,false).visible)
	await frame(tree,out,"middle")
	if "--skip-arrival" in args:
		var skip:=InputEventKey.new();skip.keycode=KEY_ESCAPE;skip.pressed=true
		game._unhandled_key_input(skip)
		assert(not game.pause_menu.visible)
	else:
		for i in 25:game._process(1./30.)
		assert(game._power_arrival.active() and game._power_arrival.mesh.visible and not game.hud._victory.visible)
		await frame(tree,out,"connected")
		for i in 16:game._process(1./30.)
	assert(not game._power_arrival.active() and game.hud._victory.visible and not game.sim.failed)
	assert(camera.is_equal_approx(game.world.cam.global_transform))
	assert(snapshot==[game.sim.ore,game.sim.crystals,game.sim.elapsed_ticks,game.sim.structures,game.sim.roads])
	if DisplayServer.get_name()!="headless":
		assert(game._sound.playing and game._sound.stream==game._sound_bank.get_stream("mission_complete"))
	await frame(tree,out,"report")
	var slot:=preload("res://game/mission_save.gd").capture("m02",game.sim)
	game._show_menu()
	assert(game._restore_mission_slot(slot))
	game._process(0.)
	assert(game.sim.finished and game.hud._victory.visible and not game._power_arrival.active() and not game._arrival_win_sound and not game._sound.playing)

	print("M02_POWER_ARRIVAL_OK committed, presentation-only, pause/skip or timeout, unchanged resources/network/camera")
static func frame(tree:SceneTree,out:String,label:String)->void:
	if out.is_empty() or DisplayServer.get_name()=="headless":return
	await tree.process_frame;await RenderingServer.frame_post_draw
	assert(tree.root.get_texture().get_image().save_png(out+"/"+label+".png")==OK)

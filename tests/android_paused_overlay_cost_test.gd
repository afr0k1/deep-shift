extends SceneTree
# CPU-only proxy. The game loop is driven at exactly 30fps; headless can
# measure script work but cannot measure physical Android FPS or draw calls.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	var game:=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m25")
	for n in 12:game._process(1./30.)
	var meshes:int=0
	var surfaces:int=0
	for node in game.world.find_children("*","MeshInstance3D",true,false):
		if node.is_visible_in_tree() and node.mesh!=null:
			meshes+=1;surfaces+=node.mesh.get_surface_count()
	var tick:int=game.sim.elapsed_ticks
	var stock:=[game.sim.crystals,game.sim.ore]
	var cam:Transform3D=game.world.cam.global_transform
	game._open_pause_menu()
	game._process(0.0)
	var measured:Array[float]=[]
	for repeat in 5:
		var start:=Time.get_ticks_usec()
		for n in 60:game._process(1./30.)
		measured.append(float(Time.get_ticks_usec()-start)/60.0)
	measured.sort()
	assert(game.sim.elapsed_ticks==tick and [game.sim.crystals,game.sim.ore]==stock)
	assert(game.world.cam.global_transform.is_equal_approx(cam) and game.paused)
	game._close_pause_menu()
	game._process(.5)
	assert(game.sim.elapsed_ticks>tick and not game.paused)
	print("ANDROID_PAUSED_OVERLAY_COST_US median=",measured[2]," all=",measured," visible_mesh_instances=",meshes," visible_surfaces_upper_proxy=",surfaces," unchanged_pause_state=true")
	quit()

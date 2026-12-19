extends SceneTree
const Game = preload("res://game/main.tscn")
const Campaign = preload("res://missions/campaign.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1024,768)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t08")
	game.set_process(false)
	var world = game.world
	assert(not game.sim.fog_enabled and world._closed_solid_boundary())
	assert(world._unknown_material.get_shader_parameter("surveyed_crown"))
	var outer = world._outer_solid_backfill(world.kinds)
	assert(not outer.is_empty())
	for c in outer:
		assert(world.terrain.has(c) and not world.terrain[c].visible)
	for c in world.terrain:
		if world.kinds[c] in ["solid","solid_rock"] and not outer.has(c):
			assert(world.terrain[c].visible)
	game.world.miner_pressed.emit(0)
	await process_frame
	await process_frame
	# The authored defense camera keeps the upper defence bay in view.
	var picked := Vector2i(4,6)
	var p: Vector2 = world.cam.unproject_position(Vector3(picked.x,0.01,picked.y))
	assert(world._pick(p) == picked, "working tile pick mismatch")
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = p
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = down
		root.push_input(click)
	assert(game.sim.workers[0].state == "direct_move", "native right click dispatch")
	for i in 200:
		game.sim.advance(0.05)
		if game.sim.workers[0].cell == picked: break
	assert(game.sim.workers[0].cell == picked, "native route arrival")
	print("t08 native game pick, right click, route arrival: OK")
	for key in [KEY_F2, KEY_F3, KEY_F1]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		root.push_input(event)
		assert(world.view_mode == ["top","shoulder","eye"][key - KEY_F1])
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	game.set_process(false)
	assert(game.sim.fog_enabled and not world._unknown_material.get_shader_parameter("surveyed_crown"))
	var cap: MeshInstance3D = world._unknown_cap
	var state := cap.mesh.surface_get_arrays(0)
	var orig := hash(state)
	var graphical := DisplayServer.get_name() != "headless"
	var before: Image
	if graphical:
		await process_frame
		await RenderingServer.frame_post_draw
		before = root.get_texture().get_image()
	var counter := 0
	for c in game.sim.cells:
		if game.sim.revealed.has(c): continue
		var prev: String = game.sim.cells[c]
		game.sim.cells[c] = "floor" if prev != "floor" else "crystal"
		counter += 1
	world.render(game.sim)
	assert(hash(cap.mesh.surface_get_arrays(0)) == orig)
	if graphical:
		await process_frame
		await RenderingServer.frame_post_draw
		var after := root.get_texture().get_image()
		var changed := 0
		for x in range(260,760):
			for y in range(60,220):
				if before.get_pixel(x,y) != after.get_pixel(x,y): changed += 1
		assert(changed == 0,"changed visible outer cap pixel")
		print("m02 unknown background exact match (80000 pixels)")
		print("m02 exact cap arrays after ",counter," hidden edits; mesh hash=",orig)
	# The dock and water are inside the map; only its dry outside boundary joins bedrock.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("t04")
	assert(not game.sim.fog_enabled and not world._closed_solid_boundary())
	assert(world._unknown_material.get_shader_parameter("surveyed_crown"))
	assert(world._dry_boundary_ports().size() == 8)
	assert(game.sim.get_training_rider_dock() == Vector2i(1,7))
	var rim: Dictionary = world._outer_solid_backfill(world.kinds)
	assert(not rim.is_empty())
	for c in world.terrain:
		assert(world.terrain[c].visible != rim.has(c))
		if world.kinds[c] in ["floor","base","rubble","water","lava"]:
			assert(not rim.has(c))
	# Existing fixture has no water at an edge. A water opening must stay on the original renderer.
	var at := Vector2i(1,0)
	game.sim.cells[at] = "water"
	world.render(game.sim)
	assert(world.kinds[at] == "water" and world.terrain[at].visible)
	assert(world._dry_boundary_ports().is_empty())
	assert(not world._unknown_material.get_shader_parameter("surveyed_crown"))
	assert(world.terrain.values().all(func(tile): return tile.visible))
	print("CAVERN_CONTINUITY_FRONTEND_OK closed t08, movement, follow views, hidden m02 and dry t04")
	quit()

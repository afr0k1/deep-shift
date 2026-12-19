extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const WALL := Vector2i(9,6)
const LANDING := Vector2i(9,7)
const FIRST_CRYSTAL := Vector2i(4,6)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(800,480) if args.has("--compact") else Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m15")
	var sim = game.sim
	var world = game.world
	game._process(0.0)
	assert(sim.revealed.has(WALL) and sim.revealed.has(LANDING) and not game.hud.can_use_landslide_impact())
	assert(game.hud._objective.text.contains("Укрепите") and sim.collapse_sources[WALL].bursts == 2)
	# Prove the crystal-triggered fall without waiting for the ordinary timer.
	world.focus_cell(sim.base, 6.5)
	var drill := _screen_for(world,FIRST_CRYSTAL)
	assert(not game.hud.blocks_crew_pointer(drill))
	_click(drill)
	assert(sim.queued.has(FIRST_CRYSTAL))
	var elapsed := 0.0
	for i in 300:
		sim.advance(.05)
		game._update_fog()
		elapsed += .05
		if game._unread_landslides > 0: break
	game._process(0.0)
	assert(game._unread_landslides == 1, "an actual visible fall must post exactly one alert")
	assert(sim.delivered_crystals == 1 and sim.collapse_sources[WALL].bursts == 2,
		"first delivery, not the periodic hazard: elapsed %.2f deliveries %d bursts %d" % [elapsed,sim.delivered_crystals,sim.collapse_sources[WALL].bursts])
	assert(sim.cells[LANDING] == "rubble" and game.hud.can_use_landslide_impact())
	assert(game.hud._objective.text.contains("Завал замедляет"))
	assert(_camera_target(world) == sim.base, "alert cannot take over the camera")
	var tile: MeshInstance3D = world.terrain[LANDING]
	var exposed: ShaderMaterial = tile.get_surface_override_material(1)
	assert(exposed.get_shader_parameter("layer") == 2, "visible ice rubble uses a separate fracture material")
	assert(tile.get_surface_override_material(0) == world.terrain[sim.base].get_surface_override_material(0))
	_assert_rubble_meshes(world.cavern_art)
	for arg in args:
		if DisplayServer.get_name() == "headless" or not arg.begins_with("--overview="): continue
		# Use the regular mission-wide camera, not the tight rockfall jump.
		world.center = world._target_center
		world.focus_cells = world._target_extent
		world.pan = Vector3.ZERO
		world._fit()
		game._process(0.0)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(arg.trim_prefix("--overview=")) == OK)
	var surveyed: Dictionary = sim.revealed.duplicate()
	_click(game.hud._landslide_impact.get_global_rect().get_center())
	assert(_camera_target(world) == LANDING and sim.revealed == surveyed and game._unread_landslides == 1)
	var center := root.get_visible_rect().get_center()
	assert(world._pick(center) == LANDING, "the jump must put visible rubble in the center, not behind a wall")
	var hover := InputEventMouseMotion.new()
	hover.position = center
	hover.global_position = hover.position
	root.push_input(hover,true)
	game._process(0.0)
	for arg in args:
		if DisplayServer.get_name() == "headless" or arg.begins_with("--") or not arg.ends_with(".png"): continue
		assert(game.hud._objective.get_line_count() <= 2)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(arg) == OK)
		break

	# The loose rock remains in the save; the informational inbox does not replay.
	_key(KEY_F5)
	_click(center)
	game._process(0.0)
	assert(sim.queued.has(LANDING), "the centered rubble is actionable without moving the camera")
	game.hud.menu_requested.emit()
	await process_frame
	_click(game.menu._continue_button.get_global_rect().get_center())
	await process_frame
	game._process(0.0)
	assert(game.current_id == "m15" and sim.cells[LANDING] == "rubble" and not sim.queued.has(LANDING)
		and game.hud._objective.text.contains("Завал замедляет") and not game.hud.can_use_landslide_impact())
	world.focus_cell(LANDING, 6.5)
	var rubble_point := _screen_for(world,LANDING)
	assert(not game.hud.blocks_crew_pointer(rubble_point))
	_click(rubble_point)
	game._process(0.0)
	assert(sim.queued.has(LANDING) and game.hud._objective.text.contains("Расчистка завала назначена"))
	for i in 550:
		sim.advance(.05)
		game._update_fog()
		if sim.cells[LANDING] != "rubble": break
	game._process(0.0)
	assert(sim.cells[LANDING] == "floor" and not game.hud._objective.text.contains("Расчистка завала назначена"))
	assert(sim.oxygen_remaining > 100.0)
	var air_after_clear: float = sim.oxygen_remaining
	# Leaving the wall unreinforced makes a separate recurring fall possible.
	for i in 200:
		sim.advance(.05)
		if sim.collapse_sources[WALL].warning: break
	game._process(0.0)
	assert(game.hud._rockfall_warning.visible and not game.hud.can_use_landslide_impact()
		and sim.cells[LANDING] == "floor")
	for i in 40:
		sim.advance(.05)
		if game._unread_landslides > 0: break
	game._process(0.0)
	assert(game._unread_landslides == 1 and game.hud.can_use_landslide_impact()
		and not game.hud._rockfall_warning.visible and sim.cells[LANDING] == "rubble")
	print("M15_ROCKFALL_FRONTEND_OK: first delivery %.2fs sim, focus, saved rubble, clear at 1x (air %.1f), later warning and separate fall" % [elapsed,air_after_clear])
	quit(0)

func _assert_rubble_meshes(art) -> void:
	for seed in 9:
		var low: MeshInstance3D = art.tile_with_neighbors("rubble",seed,0,1,true)
		var mid: MeshInstance3D = art.tile_with_neighbors("rubble",seed,0,2,true)
		var high: MeshInstance3D = art.tile_with_neighbors("rubble",seed,0,3,true)
		var regular: MeshInstance3D = art.tile_with_neighbors("rubble",seed,0,1)
		var reused: MeshInstance3D = art.tile_with_neighbors("rubble",seed,0,1,true)
		var size: Vector3 = high.mesh.get_aabb().size
		assert(low.mesh != regular.mesh and low.mesh == reused.mesh)
		assert(low.get_meta("pick_height") < mid.get_meta("pick_height")
			and mid.get_meta("pick_height") < high.get_meta("pick_height"))
		assert(size.x <= 1.06 and size.z <= 1.06 and float(high.get_meta("pick_height")) < .52, "ice debris stays low and inside its working tile: " + str(size))
		for art_node in [low,mid,high,regular,reused]: art_node.free()

func _screen_for(world, tile: Vector2i) -> Vector2:
	for y in [0.0,.13,.26,.4,.65,.95,1.3,1.65]:
		for z in [0.,-.23,.23]:
			var p: Vector2 = world.cam.unproject_position(Vector3(tile.x,y,tile.y+z))
			if world._pick(p) == tile:
				return p
	assert(false, "not pickable: " + str(tile))
	return Vector2.INF

func _camera_target(world) -> Vector2i:
	var p: Vector3 = world.center + world.pan
	return Vector2i(roundi(p.x),roundi(p.z))

func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.global_position = pos
		event.pressed = down
		root.push_input(event,true)

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)

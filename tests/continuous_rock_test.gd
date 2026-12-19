extends SceneTree
## Run headless for topology checks, or with the regular graphical preview runtime
## to additionally compare exact rendered pixels between two unseen layouts.
const View := preload("res://game/mine_view.gd")
const Sim := preload("res://game/mine_sim.gd")
const Lighting := preload("res://game/visual/mine_lighting.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1050, 670)
	var view := View.new()
	root.add_child(view)
	var lighting: Node3D
	if OS.get_cmdline_user_args().has("--production-lighting"):
		lighting = Lighting.new()
		view.add_child(lighting)
		lighting.setup(view.cam)
	else:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = Vector3(-62, -23, 0)
		light.light_energy = 1.07
		light.shadow_enabled = true
		view.add_child(light)
	var s := Sim.new()
	s.load_mission({"rows": [
		"SSSSSSSSSS",
		"SBW.#...CS",
		"S...S.~..S",
		"S...S.~..S",
		"SSSSS....S",
		"S..C...L.S",
		"SSSSSSSSSS",
	], "goal": 9})
	s.workers.clear()
	# The Tool Store roof rotates with real time, unrelated to hidden terrain.
	s.structures.clear()
	# The view also installs a fallback Tool Store on cells of kind base.
	s.cells[s.base] = "floor"
	s.fog_enabled = true
	for y in range(1,4):
		for x in range(1,5):
			s.revealed[Vector2i(x,y)] = true
	view.render(s)
	var exposed := Vector2i(4,1)
	var concealed := Vector2i(7,3)
	assert(view.kinds[concealed] == "fog" and view.kinds[exposed] == "wall")
	assert(view._wall_height(exposed) >= 1.95)
	assert(view.get_node_or_null("CavernRim") == null)
	var same_cells: Dictionary = s.cells.duplicate()
	for sample in [
		[Vector3(10,9,13), Vector3(3.8,0.65,2.7)],
		[Vector3(-8,6,9), Vector3(3.4,0.70,2.7)],
		[Vector3(20,24,16), Vector3(3.0,0.30,3.0)],
	]:
		s.cells.assign(same_cells)
		view.render(s)
		_camera(view, sample)
		if lighting != null:
			lighting.render(s, view.terrain_revision())
		assert(view._pick(view.cam.unproject_position(Vector3(concealed.x, 1.95, concealed.y))) != concealed)
		var before := await _frame()
		var revision := view._terrain_revision
		for cell in s.cells:
			if not s.revealed.has(cell):
				s.cells[cell] = ["floor", "lava", "water", "hard_rock"][(cell.x * 17 + cell.y * 29) % 4]
		view.render(s)
		_camera(view, sample)
		if lighting != null:
			lighting.render(s, view.terrain_revision())
		assert(view.kinds[concealed] == "fog" and view._terrain_revision == revision,
			"an unseen change must not rebuild any visible ground or walls")
		var after := await _frame()
		if before != null and after != null:
			assert(before.get_data() == after.get_data(), "hidden contents can never change the rendered frame")
	s.cells.assign(same_cells)
	s.cells[exposed] = "floor"
	for y in range(1,4):
		for x in range(5,9):
			s.revealed[Vector2i(x,y)] = true
	view.render(s)
	assert(view.kinds[exposed] == "floor" and view.kinds[concealed] == "floor")
	assert(view.kinds[Vector2i(7,5)] == "fog")
	print("ENDLESS_ROCK_HIDDEN_LAYOUT_INVARIANCE_OK ", DisplayServer.get_name())
	quit()

func _camera(view, sample: Array) -> void:
	view.cam.position = sample[0]
	view.cam.look_at(sample[1])
	view.refresh_cutaway()

func _frame() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

extends SceneTree
## GPU smoke test for the rock matrix and classic crystal materials in Godot's native renderers.

const Art := preload("res://game/visual/pile_art.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("A real viewport is required.")
		return
	root.size = Vector2i(320,200)
	var art := Art.new()
	for i in 2:
		var piece := art.carried("ore" if i==0 else "crystal")
		root.add_child(piece)
		piece.position = Vector3(-.2 if i==0 else .2,.094,0)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0,.64,1.25)
	camera.look_at(Vector3(0,.096,0))
	camera.fov = 41
	camera.current = true
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#171a27")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b5c5ce")
	environment.ambient_light_energy = .66
	camera.environment = environment
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-66,24,0)
	key.light_energy = 1.1
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var actual := root.get_texture().get_image()
	var bright_green := 0
	var warm := 0
	for y in range(66,151):
		for x in range(66,254):
			var c := actual.get_pixel(x,y)
			if c.g > c.r*1.10 and c.g > c.b*1.32 and c.g > .105:
				bright_green += 1
			if c.r > c.b*1.14 and c.r > .14:
				warm += 1
	if bright_green < 120 or warm < 100:
		_fail("Missing mineral color families: green=%d, warm=%d." % [bright_green,warm])
		return
	print("MINERAL_RENDERER_OK ",RenderingServer.get_current_rendering_method()," green=",bright_green," warm=",warm)
	quit(0)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)

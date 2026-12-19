extends SceneTree
## Small native shader smoke test, useful even when Vulkan is software-rendered.

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A rendered viewport is needed for the shader smoke test.")
		quit(1)
		return
	root.size = Vector2i(640, 480)
	var room := preload("res://game/visual/cavern_art.gd").new()
	var board: MeshInstance3D = room.tile_with_neighbors("water", 2, 0)
	root.add_child(board)
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/visual/navigable_water.gdshader")
	material.set_shader_parameter("shore",Vector4.ONE)
	board.set_surface_override_material(0,material)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(1.30,1.50,1.19)
	camera.look_at(Vector3.ZERO)
	camera.fov = 43.0
	camera.current = true
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#171a27")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#aecacd")
	environment.ambient_light_energy = 0.62
	camera.environment = environment
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-62.0,12.0,0.0)
	key.light_energy = 0.72
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var actual := root.get_texture().get_image()
	var center := actual.get_pixel(actual.get_width()/2,actual.get_height()/2)
	if center.b < 0.05 or center.b > 0.49 or center.r >= center.b:
		push_error("Unexpected rendered water color: %s (%s)" % [str(center),RenderingServer.get_current_rendering_method()])
		quit(1)
		return
	print("WATER_RENDERER_OK ",RenderingServer.get_current_rendering_method()," ",center)
	quit(0)

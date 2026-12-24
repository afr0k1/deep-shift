extends SceneTree
## Actual water/lava shader smoke-and-motion sample for Compatibility or Forward+.
func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("A rendered viewport is needed.")
		return
	root.size = Vector2i(320,210)
	var art := preload("res://game/visual/cavern_art.gd").new()
	var shaders := [preload("res://game/visual/navigable_water.gdshader"),preload("res://game/visual/moltencore_lava.gdshader")]
	var materials: Array[ShaderMaterial] = []
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(0,3.8,1.9)
	camera.look_at(Vector3.ZERO)
	camera.fov = 43
	camera.current = true
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#171a27")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#aecacd")
	environment.ambient_light_energy = 0.62
	camera.environment = environment
	for i in 2:
		var board := art.tile_with_neighbors("water" if i == 0 else "lava", 2, 15) as MeshInstance3D
		root.add_child(board)
		board.position.x = -0.62 if i == 0 else 0.62
		var m := ShaderMaterial.new()
		m.shader = shaders[i]
		m.set_shader_parameter("shore",Vector4.ZERO)
		m.set_shader_parameter("flow_direction",Vector2.RIGHT)
		if i == 1:
			m.set_shader_parameter("strata",preload("res://game/visual/cave_stone.png"))
			m.set_shader_parameter("raft_data",preload("res://game/visual/lava_rafts.png"))
		m.set_shader_parameter("capture_time",0.31)
		board.set_surface_override_material(0,m)
		materials.append(m)
	var key := DirectionalLight3D.new()
	root.add_child(key)
	key.rotation_degrees = Vector3(-62.0,12.0,0.0)
	key.light_energy = 0.72
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var a := root.get_texture().get_image()
	for m in materials: m.set_shader_parameter("capture_time",2.01)
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var b := root.get_texture().get_image()
	for i in 2:
		var at := Vector2i(camera.unproject_position(Vector3(-0.62 if i == 0 else 0.62,0,0)))
		var abs_change := 0.0
		var average := Color(0,0,0,0)
		for dy in range(-9,10):
			for dx in range(-9,10):
				var u := a.get_pixelv(at+Vector2i(dx,dy))
				var v := b.get_pixelv(at+Vector2i(dx,dy))
				abs_change += absf(u.r-v.r)+absf(u.g-v.g)+absf(u.b-v.b)
				average += (u+v)*0.5
		average /= 361.0
		abs_change /= 1083.0
		var valid_color := average.b > average.r and average.b > 0.03 if i == 0 else average.r > average.b*1.35 and average.r > 0.10
		if not valid_color or average.a < 0.99 or abs_change < (0.002 if i == 0 else 0.02):
			_fail("Unexpected liquid render %d color=%s temporal_delta=%f" % [i,average,abs_change])
			return
		print("LIQUID_RENDERER_OK ",RenderingServer.get_current_rendering_method()," ",i," color=",average," temporal_delta=",abs_change)
	quit(0)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)

extends SceneTree
## A body's heading must be coherent at tile seams and independent of fog geometry.
const Flow := preload("res://game/visual/liquid_currents.gd")
const View := preload("res://game/mine_view.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var visible := {}
	for y in range(7):
		for x in range(10):
			visible[Vector2i(x,y)] = "fog"
	for x in range(1,8):
		visible[Vector2i(x,2)] = "water"
	for y in range(3,7):
		visible[Vector2i(1,y)] = "lava"
	visible[Vector2i(3,3)] = "floor"
	var flow := Flow.solve(visible)
	assert(flow.size() == 11)
	var horizontal := Flow.direction(flow[Vector2i(1,2)].heading)
	var vertical := Flow.direction(flow[Vector2i(1,4)].heading)
	assert(horizontal.dot(Vector2.RIGHT) > .99 and vertical.dot(Vector2.DOWN) > .99)
	for x in range(1,8):
		assert(flow[Vector2i(x,2)].heading == flow[Vector2i(7,2)].heading)
	# Expanding a known river bank holds the heading while adding its new cells.
	for y in [0,1,3,4,5]:
		visible[Vector2i(7,y)] = "water"
	var extended := Flow.solve(visible,flow)
	assert(extended[Vector2i(7,5)].heading == flow[Vector2i(7,2)].heading)
	for p in visible:
		if visible[p] == "fog":
			assert(not extended.has(p))
	var world := View.new()
	root.add_child(world)
	var upstream := world._water_material(6,false,flow[Vector2i(1,2)].heading)
	var downstream := world._water_material(14,false,flow[Vector2i(7,2)].heading)
	assert(upstream != downstream and upstream.get_shader_parameter("shore") != downstream.get_shader_parameter("shore"))
	assert(upstream.get_shader_parameter("flow_direction") == downstream.get_shader_parameter("flow_direction"))
	var molten := world._water_material(5,true,flow[Vector2i(1,4)].heading)
	assert(molten.get_shader_parameter("flow_direction").dot(Vector2.DOWN) > .99)
	print("LIQUID_FLOW_OK: shared world heading, distinct shore masks, stable flood expansion and no hidden topology")
	quit(0)

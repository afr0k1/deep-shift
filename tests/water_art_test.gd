extends SceneTree
## Bank variants may alter relief, never the water grid. Wake follows the real boat.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Cavern := preload("res://game/visual/cavern_art.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var art = Cavern.new()
	for mask in range(16):
		for variant in range(9):
			var water: MeshInstance3D = art.tile_with_neighbors("water",variant,mask)
			var surface: PackedVector3Array = water.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var min_x := INF
			var max_x := -INF
			var min_z := INF
			var max_z := -INF
			for p in surface:
				assert(is_equal_approx(p.y,-0.009))
				min_x = minf(min_x,p.x)
				max_x = maxf(max_x,p.x)
				min_z = minf(min_z,p.z)
				max_z = maxf(max_z,p.z)
			assert(is_equal_approx(min_x,-0.5) and is_equal_approx(max_x,0.5) and is_equal_approx(min_z,-0.5) and is_equal_approx(max_z,0.5))
			assert(water.mesh.get_aabb().end.y < 0.10)
			if mask == 15:
				assert(water.mesh.get_surface_count() == 1, "interior water has no bank mesh")
			water.free()
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m11")
	game.set_process(false)
	# The revised mission starts without stock. Mine the actual western seams
	# to fund the optional Rapid Rider before checking its rendered wake.
	game.hud.select_mode("dig")
	for cell in [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8), Vector2i(5,9)]:
		game.world.tile_pressed.emit(cell)
	for i in 450:
		game.sim.advance(0.05)
		game._update_fog()
	assert(game.sim.crystals == 6 and not game.sim.finished)
	var dock := Vector2i(3,10)
	for step in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10],["docks",3,10]]:
		game.hud.select_mode(step[0])
		game.world.tile_pressed.emit(Vector2i(step[1],step[2]))
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(dock)
	game.hud.transport_training_requested.emit()
	for i in 145:
		game.sim.advance(0.05)
		game._update_fog()
	assert(game.sim.workers.any(func(w): return w.get("sailor",false)))
	game.hud.select_mode("vehicle_rider")
	game.world.tile_pressed.emit(dock)
	var detected := false
	for i in 240:
		game.sim.advance(0.05)
		game._update_fog()
		game.world.render(game.sim)
		if game.world._wake_strength > 0.15:
			detected = true
			break
	assert(detected, "moving boat must create a visible wake")
	var q: Vector4 = game.world._wake_ship
	var cell := Vector2i(roundi(q.x),roundi(q.y))
	assert(game.sim.cells.get(cell) == "water" and game.sim.revealed.has(cell))
	for material in game.world._water_materials.values():
		assert(float(material.get_shader_parameter("wake_strength")) > 0.15)
		assert(material.get_shader_parameter("wake_ship") == q)
		assert(material.get_shader_parameter("wake_geometry") == game.world._wake_geometry and game.world._wake_geometry.x>=.50)
	for i in 80:
		# Disabled Node processing has no reliable implicit delta on the
		# headless host. Model a real 60 Hz render interval for coast-down.
		game.world.render(game.sim,1./60.)
	assert(is_zero_approx(game.world._wake_strength), "stopped boat's wake must disappear")
	for material in game.world._water_materials.values():
		assert(is_zero_approx(float(material.get_shader_parameter("wake_strength"))))
	for i in 12:
		game.sim.advance(0.05)
		game._update_fog()
		game.world.render(game.sim)
	assert(game.world._wake_strength > 0.0, "wake can be active when the player restarts")
	game.hud.restart_requested.emit()
	assert(is_zero_approx(game.world._wake_strength), "wake must not persist to a new mission")
	for material in game.world._water_materials.values():
		assert(is_zero_approx(float(material.get_shader_parameter("wake_strength"))))
	print("WATER_ART_OK: 144 intact water variants, real visible boat wake, gradual settling and no stale mission wake")
	quit()

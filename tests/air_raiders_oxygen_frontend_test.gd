extends SceneTree
## The actual damaged Air Raiders network, recovery gauge and saved switch.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m21")
	assert(game.world._frozen_geology)
	game.set_process(false)
	var gap := Vector2i(2,8)
	var support := Vector2i(1,8)
	var start: float = game.sim.oxygen_remaining
	assert(game.sim.oxygen_economy and is_equal_approx(start,80.0) and game.sim.workers.size() == 7)
	assert(game.sim.oxygen_rate() < 0 and not game.sim.structures[support].powered)
	_check_art(game,support,false)
	_order(game,"dig",gap)
	_for(game,230)
	var low: float = game.sim.oxygen_remaining
	assert(low < start - 9.0)
	_order(game,"road",gap)
	assert(game.sim.structures[support].powered and game.sim.oxygen_rate() > 0)
	_check_art(game,support,true)
	_for(game,50)
	var recovered: float = game.sim.oxygen_remaining
	assert(recovered > low and recovered < start)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png"):
		game._process(0.0)
		var center := Vector3(support.x,.55,support.y)
		game.world.cam.fov = 40
		game.world.cam.position = center+Vector3(2.2,2.4,2.7)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	_order(game,"dig",support)
	game.hud.structure_power_requested.emit()
	assert(not game.sim.structures[support].powered and game.sim.oxygen_rate() < 0)
	_check_art(game,support,false)
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png"):
		game._process(0.0)
		var center := Vector3(support.x,.55,support.y)
		game.world.cam.fov = 40
		game.world.cam.position = center+Vector3(2.2,2.4,2.7)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0].trim_suffix(".png")+"-off.png") == OK)
	var stock := Vector2i(game.sim.ore, game.sim.crystals)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.oxygen_economy and is_equal_approx(Save.read_slot().state.oxygen_remaining,recovered))
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.oxygen_rate() < 0 and is_equal_approx(game.sim.oxygen_remaining,recovered))
	_check_art(game,support,false)
	assert(game.world._frozen_geology and stock == Vector2i(game.sim.ore, game.sim.crystals))
	_order(game,"dig",support)
	game.hud.structure_power_requested.emit()
	assert(game.sim.oxygen_rate() > 0)
	_check_art(game,support,true)
	_for(game,680)
	assert(is_equal_approx(game.sim.oxygen_remaining,start) and game.sim.oxygen_rate() == 0.0)
	assert(game.sim.goal == 40 and game.sim.stored_crystal_goal and not game.sim.finished)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m22")
	assert(game.current_id == "m22" and not game.world._frozen_geology)
	print("AIR_RAIDERS_OXYGEN_FRONTEND_OK: icy geology across Continue plus real drain, repair, refill, saved stock and power switch")
	quit(0)

func _check_art(game, cell: Vector2i, powered: bool) -> void:
	game.world.render(game.sim,0.02)
	var station := game.world.buildings[cell].node.get_node("support_station") as MeshInstance3D
	var motion: Node3D = game.world.buildings[cell].mechanism
	assert(motion.powered == powered and motion.vapor.size() == 6)
	var prev: float = motion.vapor_time
	for puff in motion.vapor: assert(puff.is_visible_in_tree() == powered)
	if powered:
		motion._process(.20)
		assert(motion.vapor_time != prev and motion.vapor[1].position.y > .95)
	var lamps := 0
	var foundation := false
	var bounds := station.mesh.get_aabb()
	assert(bounds.size.x > .90 and bounds.size.z > .90 and bounds.end.y > .89)
	for i in station.mesh.get_surface_count():
		var material := station.mesh.surface_get_material(i)
		if material is ShaderMaterial and material.shader.resource_path.ends_with("teleport_foundation.gdshader"):
			foundation = true
		if material is StandardMaterial3D and material.resource_name in ["LampAmber","LampLime"]:
			assert(material.emission_enabled == powered)
			lamps += 1
			var points: PackedVector3Array = station.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			if material.resource_name == "LampLime":
				for p in points: assert(p.y > .89)
			else:
				var left := false
				var right := false
				for p in points:
					left = left or p.x < -.18
					right = right or p.x > .18
				assert(left and right)
	assert(lamps == 2 and foundation)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _for(game, steps: int) -> void:
	for i in steps:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

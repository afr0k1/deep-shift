extends SceneTree
## Use the shipped Oresome! mission and the actual construction and inspection HUD.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var support := Vector2i(1,6)
	var gap := Vector2i(2,8)
	var refinery := Vector2i(2,9)
	var rear := refinery+Vector2i.DOWN
	assert(not game.sim.structures[support].powered and game.sim.rubble_depth[gap] == 2)
	_act(game,"dig",gap)
	_tick(game,200)
	_act(game,"road",gap)
	assert(game.sim.structures[support].powered)
	_act(game,"dig",Vector2i(5,8))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:
		_act(game,"dig",c)
	_tick(game,450)
	assert(game.sim.ore >= 30 and game.sim.crystals >= 3)
	game.hud.select_mode("ore_refinery")
	assert(game.hud._refinery_orientation_active)
	assert(game._dock_facing==Vector2i.RIGHT)
	for rotation in 3: game.hud._dock_heading_button.pressed.emit()
	assert(game._dock_facing==Vector2i.UP)
	_act(game,"ore_refinery",refinery)
	assert(not game.sim.structures.has(refinery), "powered Support Station upgrade is mandatory")
	_act(game,"upgrade",support)
	_act(game,"ore_refinery",refinery)
	_act(game,"dig",rear)
	assert(game._selected_structure==refinery and game.sim.structures[refinery].refinery_facing==Vector2i.UP)
	assert(game.sim.refinery_back_owner(rear)==refinery and game.sim._route(game.sim.base,rear,false)==null)
	assert(game.sim.single_cell_placement_preview(rear,"road").role=="invalid")
	assert(game.sim.structures[refinery].powered and game.hud._refinery_action.visible)
	assert(game.hud._refinery_label.text.contains("5 руды"))
	game._process(0.0)
	var model := game.world.buildings[refinery].node.get_node("ore_refinery") as MeshInstance3D
	var bounds := model.mesh.get_aabb()
	assert(bounds.size.x>.90 and bounds.size.z>1.90 and bounds.end.y<.72)
	var matte := false
	for i in model.mesh.get_surface_count():
		var mat := model.mesh.surface_get_material(i)
		if mat is ShaderMaterial and mat.shader.resource_path.ends_with("teleport_foundation.gdshader"): matte = true
	assert(matte)
	var initial: int = game.sim.ore
	game.hud._refinery_action.pressed.emit()
	assert(game.hud._refinery_action.text == "Отменить" and game.sim.ore == initial - 5)
	game.hud._refinery_action.pressed.emit()
	assert(game.sim.ore == initial and game.hud._refinery_action.text == "Переработать")
	game.hud._refinery_action.pressed.emit()
	var seen_casting := false
	var seen_transport := false
	for i in 740:
		_tick(game,1)
		if not seen_casting and game.sim.workers.any(func(w): return w.state == "refinery_processing"):
			game._process(0.0)
			seen_casting = game.world._refinery_glows.has(refinery)
			if seen_casting:
				assert(game.sim.workers.any(func(w): return w.state=="refinery_processing" and w.cell==gap))
				assert(game.world._refinery_glows[refinery].position.distance_to(Vector3(rear.x,.38,rear.y))<.01)
			if seen_casting:
				var args := OS.get_cmdline_user_args()
				if DisplayServer.get_name() != "headless" and not args.is_empty() and args[-1].ends_with(".png"):
					var center := Vector3(refinery.x,.38,refinery.y+.45)
					game.world.cam.fov = 40
					game.world.cam.position = center+Vector3(.32,5.5,-2.15)
					game.world.cam.look_at(center)
					game.world.refresh_cutaway()
					await RenderingServer.frame_post_draw
					assert(root.get_texture().get_image().save_png(args[-1]) == OK)
		if not seen_transport and game.sim.workers.any(func(w): return w.cargo == "stud"):
			game._process(0.0)
			seen_transport = game.world.miners.any(func(m): return m.has_node("StudCargo") and m.get_node("StudCargo").visible)
		if game.sim.studs == 1: break
	assert(seen_casting and seen_transport and game.sim.studs == 1)
	game._process(0.0)
	assert(game.hud._stud_count.visible and game.hud._stud_count.text.contains("1"))
	var before_upgrade: int = game.sim.ore
	_act(game,"upgrade",rear)
	assert(game.sim.studs == 0 and game.sim.ore == before_upgrade)
	_act(game,"dig",refinery)
	assert(game.hud._refinery_label.text.contains("4 руды"))
	print("REFINERY_FRONTEND_OK: Oresome two-block build, forward road work, active rear casting and loaded worker, upgrade via press")
	quit(0)

func _act(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()

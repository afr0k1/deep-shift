extends SceneTree
## Real Fire 'n' Water, rotate through HUD, complete correctly and launch at the reserved wet cell.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size=Vector2i(800,480) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m19")
	game.set_process(false)
	var dock := Vector2i(9,8)
	var land := Vector2i(8,8)
	var berth := Vector2i(10,8)
	assert(game.sim.docks_footprint_enabled and game.sim.goal == 35)
	game.hud.select_mode("docks")
	assert(game.sim.preview_dock_footprint(dock,Vector2i.RIGHT) == {"land":land,"berth":berth,"valid":true})
	var stock := Vector2i(game.sim.ore,game.sim.crystals)
	game.hud.dock_orientation_requested.emit()
	assert(game._dock_facing == Vector2i.DOWN)
	game.world.tile_pressed.emit(dock)
	assert(not game.sim.construction_sites.has(dock) and Vector2i(game.sim.ore,game.sim.crystals) == stock)
	for i in 3: game.hud.dock_orientation_requested.emit()
	assert(game._dock_facing == Vector2i.RIGHT)
	game.world.tile_pressed.emit(dock)
	assert(game.sim.construction_sites[dock].dock_facing == Vector2i.RIGHT)
	assert(game.sim.construction_sites[dock].delivered == 0 and not game.sim.structures.has(dock))
	_for(game,60)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.construction_sites[dock].dock_facing == Vector2i.RIGHT)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.construction_sites[dock].dock_facing == Vector2i.RIGHT)
	assert(_to(game,func(): return game.sim.structures.has(dock),1250))
	game.world.render(game.sim)
	assert(game.sim.structures[dock].dock_facing == Vector2i.RIGHT and game.sim.roads[land])
	var model: Node3D = game.world.buildings[dock].node
	assert(model.get_child_count() == 2 and is_equal_approx(model.rotation.y,PI/2))
	assert(_to(game,func():return game.sim.workers.all(func(w):return w.cell!=dock) and game.sim.workers.any(func(w):return w.state=="idle"),200))
	game.hud.select_mode("vehicle_rider")
	game.world.tile_pressed.emit(dock)
	assert(_to(game,func(): return game.sim.workers.any(func(w): return w.vehicle == "rapid_rider" and w.ferry_home == berth),500))
	assert(not game.sim.finished and game.sim.goal == 35)
	assert(game.sim._route(dock,game.sim.base,false).front()==land)
	game.hud.select_mode("dig")
	game._process(0.0)
	var gantry:Node3D=game.world.buildings[dock].node.get_node("DockGantry")
	var lime_parts:int=0
	var foundation_parts:int=0
	for part in gantry.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var material:Material=part.mesh.surface_get_material(i)
			if material is StandardMaterial3D and material.resource_name=="LampLime":
				assert(material.emission_enabled)
				lime_parts+=1
			var over:Material=part.get_surface_override_material(i)
			if over is ShaderMaterial and over.shader.resource_path.ends_with("teleport_foundation.gdshader"): foundation_parts+=1
	assert(lime_parts>0 and foundation_parts>0)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		var center:=Vector3(9.45,.38,8)
		game.world.cam.position=center+Vector3(4.1,5.0,2.1)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	print("ORIENTED_DOCKS_FRONTEND_OK: HUD rotation, no invalid debit, saved foundation, model and exact berth")
	quit(0)

func _for(game, steps: int) -> void:
	for i in steps:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _to(game, predicate: Callable, frames: int) -> bool:
	for i in frames:
		if predicate.call(): return true
		_for(game,1)
	return predicate.call()

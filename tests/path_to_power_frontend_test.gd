extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800,480) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	if not _expect(game.current_id == "m02" and game.sim.classic_power, "start Path to Power from unlocked mission menu"):
		return
	var old := "--legacy-repro" in OS.get_cmdline_user_args()
	var reserve := Vector2i(4,3)
	var gate := Vector2i(13,2)
	var deep_reserve := Vector2i(16,3)
	if not old and not _expect(game.sim.fog_enabled and game.sim.revealed.has(gate)
			and not game.sim.revealed.has(deep_reserve), "the marked gate is known without revealing the optional reserve"):
		return
	var pad := Vector2i(1,3)
	var expanded:bool="--full-plant" in OS.get_cmdline_user_args()
	var plant := Vector2i(2,6) if expanded else Vector2i(1,2)
	var seams: Array = game.sim.cells.keys().filter(func(cell): return game.sim.cells[cell] in ["crystal","ore"])
	if not _expect(seams.size() == 9 and game.sim.ore == 30, "start with original nine resource walls and thirty ore"):
		return
	var capture_args := OS.get_cmdline_user_args()
	if "--seams" in capture_args and DisplayServer.get_name() != "headless":
		game.world.focus_cell(Vector2i(5,1),4.4,PI*.10)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(capture_args[0]) == OK)
	var invalid_rock := Vector2i(11,4)
	game.hud.priority_requested.emit("toggle_auto_collect")
	_click(game, "dig", invalid_rock)
	for cell in seams:
		_click(game, "dig", cell)
	var excavation_done := func() -> bool:
		return seams.all(func(cell): return game.sim.cells[cell] == "floor" and game.sim.piles.has(cell))
	if not _expect(_until(game,excavation_done,240.0)
		and game.sim.cells[invalid_rock] == "hard_rock" and game.sim.ore == 30 and game.sim.crystals == 0,
		"all initially visible resource walls excavate while the hard wall stays; loose minerals are not stored yet"):
		return
	for cell in seams:
		_click(game, "collect", cell)
	if not old:
		if not _expect(game.sim.piles.get(reserve,{}).get("ore") == 8, "visible reserve can be picked up with ordinary collect"):
			return
		_click(game, "collect", reserve)
	var delivery_done := func() -> bool: return game.sim.ore == (35 if old else 43) and game.sim.crystals == 4
	if not _expect(_until(game,delivery_done,330.0),
		"exact resource budget after all visible ore and crystals reach the depot"):
		return
	_click(game, "upgrade", game.sim.base)
	var roads := [Vector2i(1,4),Vector2i(1,5),Vector2i(1,6)]
	if not old:
		roads.append_array([Vector2i(1,7),Vector2i(2,7),Vector2i(3,7),Vector2i(4,7)])
	for road in roads:
		_click(game, "road", road)
		var connected := func() -> bool: return game.sim.roads.get(road,false)
		if not _expect(_until(game,connected,36.0), "staged optional road delivered and connected"):
			return
	var full_pad:bool="--full-pad" in OS.get_cmdline_user_args()
	if full_pad:
		game.hud.select_mode("teleport_pad")
		assert(game.hud._dock_heading_button.text=="Полная")
		for _i in 2:game.hud.dock_orientation_requested.emit()
		assert(game.world.full_pad_preview and game._dock_facing==Vector2i.DOWN)
		assert(game.sim.single_cell_placement_preview(pad,"teleport_pad",Vector2i.DOWN).get("role")=="valid",str(game.sim.single_cell_placement_preview(pad,"teleport_pad",Vector2i.DOWN)))
	_click(game, "teleport_pad", pad)
	if full_pad:
		assert(game.sim.construction_sites[pad].pad_facing==Vector2i.DOWN)
		assert(not game.sim.can_reclaim_training_road(pad+Vector2i.DOWN))
		game.hud.save_requested.emit()
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.sim.construction_sites[pad].pad_facing==Vector2i.DOWN)
	if not old:
		assert(game.sim.construction_sites[pad].barriers_placed==0)
		var quoted:=Vector2i(game.sim.ore,game.sim.crystals)
		assert(_until(game,func(): return game.sim.construction_sites[pad].barriers_placed==1,45.0))
		assert(game.sim.construction_sites[pad].delivered==0 and Vector2i(game.sim.ore,game.sim.crystals)==quoted)
		game.world.render(game.sim,.05);game.construction.render(game.sim);game.hud.render(game.sim)
		assert(game.construction._nodes[pad].get_node("BarrierLeft").visible and not game.construction._nodes[pad].get_node("BarrierRight").visible)
		if DisplayServer.get_name()!="headless" and capture_args.size()>0 and capture_args[-1].ends_with(".png"):
			var center:=Vector3(pad.x,.49,pad.y)
			game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
			game.world.cam.position=center+Vector3(1.7,2.4,2.2);game.world.cam.look_at(center);game.world.refresh_cutaway()
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(capture_args[-1])==OK)
		assert(_until(game,func(): return game.sim.construction_sites[pad].barriers_placed==2,45.0))
		assert(game.sim.construction_sites[pad].delivered==0)
		print("M02_ACTUAL_BARRIERS_OK physical carriers first, exact stock, material queue follows")
	var pad_built := func() -> bool: return game.sim.structures.has(pad)
	if not _expect(_until(game,pad_built,86.0),"the Teleport Pad finishes its physical deliveries"):
		return
	if full_pad: assert(game.sim.structures[pad].pad_facing==Vector2i.DOWN and not game.sim.structures[pad].powered)
	if "--return-pad" in capture_args:
		assert(game.sim.classic_building_return() and game.sim.building_return_value(pad)==Vector2i(8,0))
		assert(game.sim.roads[Vector2i(1,4)] and not game.sim.structures[pad].powered)
		assert(_until(game,func():return game.sim.workers.all(func(w):return w.state=="idle"),120.0))
		var area:Array=game.sim._building_return_footprint(pad,game.sim.structures[pad])
		for i in game.sim.workers.size():
			if game.sim.workers[i].cell in area:
				game.hud.select_mode("dig");game.world.miner_pressed.emit(i);game.world.ground_command.emit(Vector2i(3,5))
				assert(_until(game,func():return game.sim.workers[i].state=="idle" and not game.sim.workers[i].cell in area,60.0))
		game.hud.save_requested.emit();var paid_slot:=Save.read_slot()
		assert(paid_slot.version==Save.STAGED_RETURN_VERSION and paid_slot.state.structures[pad].building_paid==Vector2i(8,0))
		var bad:=paid_slot.duplicate(true);bad.state.structures[pad].building_paid=Vector2i(2,1);assert(not Save._validate(bad))
		var ore_before:int=game.sim.ore
		_click(game,"dig",pad);game._process(0.0)
		assert(game.hud._return_action.visible and not game.hud._return_action.disabled,game.sim.building_return_error(pad))
		game.hud._return_action.pressed.emit()
		assert(not game.sim.structures.has(pad) and game.sim.piles[pad].ore==8 and game.sim.ore==ore_before and game.sim.roads[Vector2i(1,4)])
		assert(not game.sim.request_return_building(pad))
		game.hud.save_requested.emit();assert(Save.read_slot().version==Save.STAGED_RETURN_VERSION)
		game.hud.menu_requested.emit();game.menu.continue_requested.emit()
		assert(not game.sim.structures.has(pad) and game.sim.piles[pad].ore==8)
		if DisplayServer.get_name()!="headless" and capture_args[-1].ends_with(".png"):
			game._process(0.0)
			var target:=Vector3(pad.x,.2,pad.y)
			game.world.cam.position=target+Vector3(2.5,3.8,2.5);game.world.cam.look_at(target);game.world.refresh_cutaway()
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(capture_args[-1].replace(".png","-Materials.png"))==OK)
		_click(game,"collect",pad)
		assert(_until(game,func():return not game.sim.piles.has(pad) and game.sim.ore==ore_before+8,180.0))
		assert(_until(game,func():return game.sim.workers.all(func(w):return w.state=="idle"),60.0))
		if full_pad:
			game.hud.select_mode("teleport_pad")
			for _i in 8:
				if game.world.full_pad_preview and game._dock_facing==Vector2i.DOWN:break
				game.hud.dock_orientation_requested.emit()
		_click(game,"teleport_pad",pad)
		assert(game.sim.construction_sites.has(pad),game.sim.message)
		assert(_until(game,pad_built,100.0))
		assert(game.sim.ore==ore_before and game.sim.building_return_value(pad)==Vector2i(8,0))
		print("M02_STAGED_RETURN_OK: eight physical ore returned, saved, collected, full pad rebuilt")
	_click(game, "upgrade", pad)
	if not _expect(game.sim.structures.get(pad,{}).get("level",0) == 2 and not game.sim.finished,
		"real upgrade, not drilling or Pad alone, opens final construction"):
		return
	game._process(0.0)
	var pad_model := game.world.buildings[pad].node.get_node("teleport_pad") as MeshInstance3D
	var foundation_surfaces: Array[Material] = []
	for i in pad_model.mesh.get_surface_count():
		var material: Material = pad_model.mesh.surface_get_material(i)
		if material is ShaderMaterial and material.shader.resource_path.ends_with("/teleport_foundation.gdshader"):
			foundation_surfaces.append(material)
	if not _expect(foundation_surfaces.size() == 1 and pad_model.get_aabb().size.x*pad_model.scale.x <= .979
			and pad_model.get_aabb().size.z*pad_model.scale.z <= .979,
			"the matte foundation is installed and fits its original tile"):
		return
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0].ends_with(".png") and "--seams" not in args and DisplayServer.get_name() != "headless":
		game.hud.select_mode("dig")
		game._process(0.0)
		if "--foundation" in args:
			game.world.focus_cell(pad, 3.6, PI*.51)
		else:
			game.world.focus_cell(Vector2i(2,6), 7.5, PI*.45)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	if expanded:
		game.hud.select_mode("power_station")
		assert(game.hud._dock_heading_button.text=="Полная")
		for _i in 3: game.hud.dock_orientation_requested.emit()
		assert(game.world.full_power_preview and game._dock_facing==Vector2i.LEFT)
	_click(game, "power_station", plant)
	if old:
		if not _expect(game.sim.ore == 11 and not game.sim.construction_sites.has(plant) and game.sim.message.contains("12"),
			"old mission is one ore short after three legitimate paths and no valid ore walls remain"):
			return
		game.hud.save_requested.emit()
		print("PATH_TO_POWER_LEGACY_BLOCK_REPRODUCED: 35 available vs 36 spent/needed")
	else:
		if not _expect(game.sim.ore == 11 and not game.sim.construction_sites.has(plant)
				and game._path_to_power_hint().contains("на востоке"), "after mining all known walls and optional road spending, the UI points to the unopened reserve"):
			return
		_click(game, "collect", deep_reserve)
		if not _expect(not game.sim.revealed.has(deep_reserve) and game.sim.ore == 11, "hidden reserve cannot be selected"):
			return
		_click(game, "dig", gate)
		if not _expect(game._path_to_power_hint().contains("в очереди"), "shortage objective acknowledges the selected wall"):
			return
		var working := func() -> bool:
			return game.sim.workers.any(func(worker):
				return worker.target == gate and worker.state == "digging" and worker.path.is_empty() and float(worker.progress) >= 0.1)
		if not _expect(_until(game,working,45.0) and not game.sim.revealed.has(deep_reserve)
			and game._path_to_power_hint().contains("Бурение восточного прохода"), "shortage objective shows actual drill progress without revealing the reserve"):
			return
		if not _expect(_until(game,func(): return game.sim.cells.get(gate) == "rubble" and game.sim.rubble_depth.get(gate,0)==1,45.0), "native dig opens a passable, single-layer surveyed wall"):
			return
		game._update_fog()
		if not _expect(game.sim.revealed.has(deep_reserve) and game._last_discovered.has(deep_reserve)
				and game.sim.message.to_lower().contains("резервная галерея") and game._path_to_power_hint().contains("в восточной галерее"),
				"real fog discovery reveals the reserve and updates the hint"):
			return
		_click(game, "collect", deep_reserve)
		if not _expect(_until(game,func(): return game.sim.ore >= 12,230.0), "reserve is physically hauled back to cover the shortage"):
			return
		if expanded:
			if not _expect(_until(game,func():return game.sim.single_cell_placement_preview(plant,"power_station",Vector2i.LEFT).get("role")=="valid",60.0),"full layout available: "+str(game.sim.single_cell_placement_preview(plant,"power_station",Vector2i.LEFT))):return
		_click(game, "power_station", plant)
		if expanded:
			assert(game.sim.construction_sites[plant].full_power_facing==Vector2i.LEFT and game.sim.experimental_plant_body_owner(plant+Vector2i.UP)==plant)
			assert(game.sim._route(game.sim.base,plant+Vector2i.UP,false)==null)
		if not _expect(game.sim.construction_sites.has(plant) and not game.sim.finished,
			"Power Station is affordable but still needs physical staged construction"):
			return
		game.hud.save_requested.emit()
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		if not _expect(game.current_id == "m02" and game.sim.construction_sites.has(plant), "continue staged build"):
			return
		if "--power-arrival" in capture_args:game.world.focus_cell(plant,5.0,.6)
		var powered_goal := func() -> bool: return game.sim.finished
		if not _expect(_until(game,powered_goal,420.0),"staged Power Station reaches the mission goal after resume: %s %s %s" % [game.sim.construction_sites,game.sim.message,game.sim.workers.map(func(w): return [w.state,w.cell,w.target])]):
			return
		if expanded:
			game.world.render(game.sim,.02)
			var body:Node3D=game.world.buildings[plant].node
			assert(body.get_node("power_station").mesh.get_aabb().size.x>1.8)
			if DisplayServer.get_name()!="headless" and args[-1].ends_with(".png"):
				var center:=Vector3(plant.x,.30,plant.y-.5)
				game.world.cam.position=center+Vector3(-2.2,4.7,1.3)
				game.world.cam.look_at(center)
				game.world.refresh_cutaway()
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_png(args[-1])==OK)
		game._process(0.0)
		if not _expect(game.sim.finished and game.sim.structures[plant].powered and game.sim.ore >= 0,
			"normal goal remains connected Power Station and reserve covers extra construction"):
			return
		if "--power-arrival" in capture_args:
			await preload("res://tests/m02_power_arrival_checks.gd").verify(game,plant,capture_args)
		print("PATH_TO_POWER_FRONTEND_OK: starter walls mined; authentic cavern discovery recovers staged build from shortage and checkpoint")
	if "--return-pad" in capture_args and FileAccess.file_exists("res://tests/fixtures/pre_staged_return_m02_v38.rrs"):
		var pre_return:=Save.read_slot("res://tests/fixtures/pre_staged_return_m02_v38.rrs")
		assert(pre_return.version==Save.FULL_PAD_VERSION and game._restore_mission_slot(pre_return))
		assert(not game.sim.classic_building_return() and game.sim.building_return_value(pad)==Vector2i.ZERO)
		assert(not game.sim.request_return_building(pad) and game.sim.structures.has(pad))
		print("M02_ACTUAL_PRE_RETURN_V38_OK: no invented receipts in historical paid pad")
	quit(0)

func _click(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _until(game, phase: Callable, cap_seconds: float) -> bool:
	for i in ceili(cap_seconds/0.05):
		if phase.call(): return true
		if game.sim.failed: return false
		game.sim.advance(0.05)
	return phase.call()

func _expect(condition: bool, label: String) -> bool:
	if not condition:
		push_error(label)
		quit(1)
	return condition

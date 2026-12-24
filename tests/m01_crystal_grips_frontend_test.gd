extends SceneTree
const Game := preload("res://game/main.tscn")
func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	var g=Game.instantiate();root.add_child(g)
	await process_frame
	root.size=Vector2i(1280,720)
	g.set_process(false);g.menu.mission_selected.emit("m01")
	var mine:=Vector2i(4,7)
	g.hud.select_mode("dig");g.world.tile_pressed.emit(Vector2i(4,4))
	var ordered:=false
	var captured:=false
	var carrier:=-1
	var frames_held:=0
	for i in 3000:
		g.sim.advance(.05);g._update_fog()
		if not ordered and g.sim.cells.get(Vector2i(4,4)) in ["floor","rubble"]:
			g.hud.select_mode("dig");g.world.tile_pressed.emit(mine);ordered=true
		var active:int=g.sim.workers.find_custom(func(w): return w.cargo=="crystal" and w.vehicle=="")
		if active<0 and carrier<0:continue
		g.world.render(g.sim,.05)
		if active>=0:
			carrier=active;frames_held+=1
		var miner:Node3D=g.world.miners[carrier]
		var grip:MeshInstance3D=miner.get_node("Suit/ArmLeft/GripLeft/GripLeftGeometry")
		var hand:=miner.get_node_or_null("HandCargo") as Node3D
		if active<0:
			assert(grip.get_surface_override_material(0)==null and captured)
			print("M01_CRYSTAL_GRIPS_OK: real excavation, carried reflection and delivery reset")
			g.queue_free();await process_frame;await process_frame;quit();return
		assert(hand!=null and hand.visible and hand.get_meta("resource_kind")=="crystal")
		assert(grip.get_surface_override_material(0)!=null)
		assert(g.world._crystal_grip_materials.size()<=3)
		if not captured and frames_held>=10 and g.sim.workers[carrier].cell.distance_to(mine)>=1.9:
			captured=true
			if not OS.get_cmdline_user_args().is_empty():
				var w:Dictionary=g.sim.workers[carrier]
				g.world.focus_cell(w.cell,5.8,PI*.24)
				g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
				await process_frame;await RenderingServer.frame_post_draw
				var xy:Vector2=g.world.cam.unproject_position(hand.global_position)
				print("HAND XY ",xy)
				assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1])==OK)
	assert(false,"ordinary M01 crystal never reached the store")

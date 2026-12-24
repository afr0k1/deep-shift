extends "../tests/support/screen_player.gd"
# Capture the real M22 view at two explicit material times. No scene arrangement,
# resources, geometry, event timers or player state changed for the photograph.
func go():
	root.size=Vector2i(1280,720);captures=true
	g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(21);assert(g.current_id=="m22");g.set_process(false);g._process(0.)
	clock_until("bank",func():return g.sim.cells[Vector2i(11,12)]=="lava",16.)
	key(KEY_F9);g.world.render(g.sim,0.)
	for t in [1.25,4.0]:
		for m in g.world._lava_materials.values():m.set_shader_parameter("capture_time",t)
		await shot("m22-surface-"+str(t))
	# Project the wetted interior so image checks do not mistake HUD or banks for lava.
	for z in range(7,11):
		var corners:PackedVector2Array=[]
		for ofs in [Vector2(-.35,-.4),Vector2(.35,-.4),Vector2(.35,.4),Vector2(-.35,.4)]:
			corners.append(g.world.cam.unproject_position(Vector3(11+ofs.x,-.009,z+ofs.y)))
		print("SURFACE_ROI ",z," ",corners)
	quit()

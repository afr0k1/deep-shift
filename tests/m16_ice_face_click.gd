extends "support/screen_player.gd"
# One physical click per known cell, not a pixel search. Separate from blind testing.
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(800,480) if "small" in args else Vector2i(1280,720)
	captures=true;g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(15);g.set_process(false);g._process(0.)
	var gate=Vector2i(13,12) if "south" in args else Vector2i(13,8)
	var block=gate+Vector2i(0,1)
	var survey=g.sim.revealed.duplicate()
	await shot("opening")
	for c in g.world.kinds:
		var tile=g.world.terrain.get(c)
		var nature=g.world.kinds[c]
		if nature=="fog":assert(tile==null)
		if nature in ["ore","crystal"]:
			assert(tile.get_surface_override_material(1).get_shader_parameter("layer")==4)
			for surface in range(2,tile.mesh.get_surface_count()):assert(tile.get_surface_override_material(surface)==null)
	for c in [block,gate]:
		var pixel=g.world.cam.unproject_position(Vector3(c.x,g.world._wall_height(c)-.07,c.y))
		var actual=g.world._pick(pixel)
		print("SINGLE ",root.size," ",c," nature=",g.world.kinds[c]," pixel=",pixel," hit=",actual)
		assert(actual==c and not g.hud.blocks_crew_pointer(pixel))
		key(KEY_1);input_click(pixel);g._process(0.);await process_frame
		print("RESPONSE ",g.sim.message)
		if c==block:assert(not g.sim.queued.has(c) and g.sim.cells[c]=="solid_rock" and g.sim.revealed==survey)
		else:assert(g.sim.queued.has(c) or g.sim.workers.any(func(w):return w.target==c))
	clock_until("ordinary click opens gate",func():return g.sim.cells[gate]!="wall",90.)
	assert(g.sim.cells[block]=="solid_rock")
	await shot("opened");print("ICE_PASS_SINGLE_OK ",gate);quit()

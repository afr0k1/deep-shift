extends "res://tests/t06_t08_standard_lesson_routes.gd"
func shot(title:String):
	await super.shot(title)
	if title!="t07-grinder-in-contact":return
	var prev:Dictionary={}
	for k in g.world._dry_crown_materials:
		var mat:ShaderMaterial=g.world._dry_crown_materials[k]
		prev[k]=mat.get_shader_parameter("unseen_sides");mat.set_shader_parameter("unseen_sides",Vector4.ZERO)
	await super.shot("baseline")
	for k in g.world._dry_crown_materials:g.world._dry_crown_materials[k].set_shader_parameter("unseen_sides",prev[k])
	await super.shot("candidate")
	var bits=g.world._unknown_cap.mesh.surface_get_arrays(0); print("MASK hash=",hash(bits)," shared=",prev.size());assert(not prev.is_empty())
	# Freeze independent time-driven FX; do not hide any game/HUD geometry.
	var old_pause=paused;var old_time:=Engine.time_scale;paused=true;Engine.time_scale=0.0
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var original:Image=root.get_texture().get_image()
	var known=g.sim.revealed.duplicate();var saved=g.sim.cells.duplicate()
	var hidden:Array=g.sim.cells.keys().filter(func(c):return not known.has(c))
	assert(hidden.size()>7)
	for substitute:String in ["floor","dirt","hard_rock","crystal","ore","water","lava"]:
		for c in hidden:g.sim.cells[c]=substitute
		g.world._sync_static_terrain(g.sim,false);g.world._sync_unknown_cap()
		await process_frame;await RenderingServer.frame_post_draw
		var copy:Image=root.get_texture().get_image();var before=original.get_data();var after=copy.get_data()
		var count:=0
		if before!=after:
			for j in range(0,before.size(),4):
				if before[j]!=after[j] or before[j+1]!=after[j+1] or before[j+2]!=after[j+2] or before[j+3]!=after[j+3]:count+=1
		print("HIDDEN_TRIAL ",substitute," cells=",hidden.size()," screen_delta=",count," cap_unchanged=",hash(g.world._unknown_cap.mesh.surface_get_arrays(0))==hash(bits))
		assert(count==0,substitute+" changed hidden pixels")
		assert(hash(g.world._unknown_cap.mesh.surface_get_arrays(0))==hash(bits))
	g.sim.cells=saved;g.world._sync_static_terrain(g.sim,false);g.world._sync_unknown_cap()
	Engine.time_scale=old_time;paused=old_pause

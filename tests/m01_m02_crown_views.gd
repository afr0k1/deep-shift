extends "res://tests/m02_standard_camera_playthrough.gd"
func go():
	if "m01" not in OS.get_cmdline_user_args():await super.go();return
	root.size=Vector2i(1280,720);captures=true;g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);g.set_process(false);g._process(0.)
	cell(Vector2i(4,4),KEY_1)
	clock_until("discover Tool Store",func():return g.sim.revealed.has(g.sim.base),80.)
	for i in 60:g._process(1./30.)
	await shot("m01-pocket")
	g.queue_free();await process_frame;await process_frame;quit()
func shot(title:String):
	if title not in ["04-stock","m01-pocket"]:return
	var prev:Dictionary={}
	for k in g.world._dry_crown_materials:
		var mat:ShaderMaterial=g.world._dry_crown_materials[k]
		prev[k]=mat.get_shader_parameter("unseen_sides");mat.set_shader_parameter("unseen_sides",Vector4.ZERO)
	await super.shot(title+"-before")
	for k in g.world._dry_crown_materials:g.world._dry_crown_materials[k].set_shader_parameter("unseen_sides",prev[k])
	await super.shot(title+"-after")

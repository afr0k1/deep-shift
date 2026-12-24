extends "res://tests/tactical_mouse_pointer_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=true;g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);g.set_process(false);g._process(0.)
	cell(Vector2i(4,4),KEY_1);clock_until("discover northern gates",func():return g.sim.revealed.has(g.sim.base),80.)
	for i in 65:g._process(1./30.)
	for step in 4:key(KEY_Q)
	g.world.render(g.sim,0.);await process_frame
	var target_data:Array=[Vector2i(7,2),Vector2i(3,2),Vector2i(11,2)]
	for q in ["medium","low"]:
		g._apply_graphics({"quality":q});g._process(0.);await process_frame
		for side in 2:
			if side==1:
				for step in 42:key(KEY_Q)
				g.world.render(g.sim,0.);await process_frame
			var prev:Dictionary={}
			for k in g.world._dry_crown_materials:
				var mat:ShaderMaterial=g.world._dry_crown_materials[k]
				prev[k]=mat.get_shader_parameter("unseen_sides");mat.set_shader_parameter("unseen_sides",Vector4.ZERO)
			motion(Vector2(105,20))
			await shot(q+str(side)+"-before")
			var bef=root.get_texture().get_image()
			for k in g.world._dry_crown_materials:g.world._dry_crown_materials[k].set_shader_parameter("unseen_sides",prev[k])
			await shot(q+str(side)+"-after")
			var aft=root.get_texture().get_image()
			for c:Vector2i in target_data:
				assert(g.sim.revealed.has(c))
				var kind:String=g.sim.cells[c]
				assert(kind in ["ore","crystal","wall","dirt"] and g.world.terrain[c].get_surface_override_material(1)==null)
				var p:=screen_cell(c);assert(p.is_finite() and not g.hud.blocks_crew_pointer(p))
				# Use only actual screen samples that still pick this object (its
				# back, adjacent bedrock and the dark surround are not counted).
				var n:=0;var ident:=0;var sum:=0.;var peak:=0.;var low:=1.
				for x in range(-10,11,2):
					for y in range(-10,11,2):
						var at:=Vector2i(p.round())+Vector2i(x,y)
						if g.world._pick(at)!=c:continue
						n+=1;var a=bef.get_pixelv(at);var b=aft.get_pixelv(at)
						low=minf(low,b.get_luminance());peak=maxf(peak,b.get_luminance());sum+=b.get_luminance()
						if a==b:ident+=1
				var cv:Vector3=g.world.center+g.world.pan
				var facing:Vector2=Vector2(g.world.cam.global_position.x-cv.x,g.world.cam.global_position.z-cv.z).normalized()
				var depth:=Vector2(c.x-cv.x,c.y-cv.z).dot(facing)
				print("WORKFACE ",q," angle=",side," kind=",kind," cell=",c," pt=",p.round()," camera_side=",depth," identical=",ident,"/",n," luma_range=",low,"..",peak," mean=",sum/maxi(1,n))
				motion(p);assert(g.world._field_tip.visible and g.world._field_tip.text.contains("бурение"))
				input_click(p);assert(g.sim.queued.has(c));input_click(p);assert(not g.sim.queued.has(c))
				assert(n>=15 and ident==n and absf(depth)>.30)
			if side==1:
				for step in 42:key(KEY_E)
				g.world.render(g.sim,0.);await process_frame
	print("M01_WORKFACES_OK medium/low two angles three clicked ores/walls; acknowledged and cancelled 12 jobs")
	g.queue_free();await process_frame;await process_frame;quit()

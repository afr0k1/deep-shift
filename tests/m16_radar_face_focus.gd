extends "support/screen_player.gd"
# Ordinary radar click -> test the actual center in the game camera with no preset progress.
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(800,480) if "small" in args else Vector2i(960,600)
	captures=true; g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(15);g.set_process(false);g._process(0.)
	key(KEY_M);await process_frame
	var r=g.radar
	input_click(r._plus_button.get_global_rect().get_center());await process_frame
	input_click(r._plus_button.get_global_rect().get_center());await process_frame
	var initial_orbit:float=g.world.orbit;var initial_zoom:float=g.world.zoom
	var known=g.sim.revealed.duplicate()
	var clicked:Array=[];r.focus_requested.connect(func(c):clicked.append(c))
	for c in [Vector2i(13,12),Vector2i(13,8)]:
		var rp=r.panel.get_global_transform_with_canvas()*r._map_point(Vector2(c))
		assert(r._cuttable_seam(c) and r._map_tooltip(r._map_point(Vector2(c))).contains("можно бурить"))
		input_click(rp);g._process(0.);await process_frame
		assert(clicked[-1]==c and g.sim.queued.is_empty())
		var center:=Vector2(root.size)*.5
		var actually:=Vector2i(g.world._pick(center))
		print("RADAR_REAL target=",c," radar pixel=",rp," camera_center=",g.world.center+g.world.pan," center_px=",center," got=",actually," type=",g.sim.cells.get(actually)," height=",g.world.terrain[c].get_meta("pick_height"))
		if not args.has("baseline"):
			assert(actually==c and is_equal_approx(g.world.orbit,initial_orbit) and is_equal_approx(g.world.zoom,initial_zoom))
			assert(g.sim.revealed==known and g.sim.queued.is_empty())
			key(KEY_1);input_click(center);g._process(0.)
			assert(g.sim.queued.has(c),"A real tap in the centre must order this same surveyed wall")
			input_click(center);g._process(0.)
			assert(not g.sim.queued.has(c))
		if args.has("baseline"):
			var vals:Array=[]
			for h in [.45,.9,1.3,1.7,2.1,2.5,2.9]:
				var p=g.world.cam.unproject_position(Vector3(c.x,h,c.y))
				vals.append([h,p,g.world._pick(p)])
			print("SAMPLES ",vals)
		await shot("map-focus-"+str(c.y))
	print("RADAR_DIAG_END");g.queue_free();await process_frame;await process_frame;quit()

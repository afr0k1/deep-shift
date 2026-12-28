extends RefCounted

static func verify(tree:SceneTree,g,heading:String,detail:String):
	var h=g.hud
	var ticks:int=g.sim.elapsed_ticks
	var stock:Array=[g.sim.ore,g.sim.crystals]
	tree.root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		tree.root.size=size;await tree.process_frame
		for mode in ["auto","compact","large"]:
			h.set_ui_scale(mode);await tree.process_frame;g._process(0.)
			assert(h._victory.is_visible_in_tree() and h._report_heading.text==heading and h._result.text==detail)
			assert(tree.root.get_visible_rect().encloses(h._victory.get_global_rect()))
			for label:Label in [h._report_heading,h._result]:
				var font:Font=label.get_theme_font("font")
				assert(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x)
				assert(h._victory.get_global_rect().encloses(label.get_global_rect()))
			assert(not h._result.get_global_rect().intersects(h._report_heading.get_global_rect()))
			assert(not h._result.get_global_rect().intersects(h._report_runtime.get_global_rect()))
			assert(not h._report_menu.get_global_rect().intersects(h._report_replay.get_global_rect()))
	assert(ticks==g.sim.elapsed_ticks and stock==[g.sim.ore,g.sim.crystals])
	print("RECOVERY_REPORT_18_OK ",heading,": ",detail)

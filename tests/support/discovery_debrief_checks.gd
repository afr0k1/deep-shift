extends RefCounted

static func active(tree:SceneTree,g,expected:String):
	var h=g.hud
	var ticks:int=g.sim.elapsed_ticks
	var state:Array=[g.sim.workers.duplicate(true),g.sim.rescued,g.sim.stranded.duplicate(),g.sim.oxygen_remaining]
	var previous:Vector2i=tree.root.size
	var previous_mode:=tree.root.content_scale_mode
	tree.root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		tree.root.size=size;await tree.process_frame
		for density in ["auto","compact","large"]:
			h.set_ui_scale(density);await tree.process_frame;g._process(0.)
			assert(not h._victory.visible and h._operations.text.contains(expected) and not h._operations.text.contains("Спасено") and h._operations.is_visible_in_tree())
			var label:Label=h._operations
			assert(h._head.get_global_rect().encloses(label.get_global_rect()) and tree.root.get_visible_rect().encloses(label.get_global_rect()))
			assert(label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x,str([size,density,label.text,label.size]))
			assert(label.get_global_rect().end.y<=h._objective.get_global_rect().position.y+.01,str([size,density,label.get_global_rect(),h._objective.get_global_rect()]))
	tree.root.size=previous;tree.root.content_scale_mode=previous_mode;h.set_ui_scale("auto");await tree.process_frame;g._process(0.)
	assert(ticks==g.sim.elapsed_ticks and state==[g.sim.workers,g.sim.rescued,g.sim.stranded,g.sim.oxygen_remaining])
	print("DISCOVERY_ACTIVE_HUD_18_OK ",expected)

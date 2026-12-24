extends "support/screen_player.gd"
# Opens an actual PC v332 blocked profile. Intentionally exercises the UI only.
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(1280,720);captures=true
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.current_id=="t03" and g.sim.ore==4 and not g.sim.finished and g.sim.staged_seams.is_empty())
	g.set_process(false);g._process(0.)
	print("OLD_SCREEN ",g.hud._objective.text)
	for size_ in [Vector2i(1280,720),Vector2i(800,480)]:
		root.size=size_;await process_frame;await process_frame
		assert(g.hud._objective.text.contains("4/5") and not g.hud._objective.text.contains("G →"))
		await shot("old-shortage-%d"%size_.x)
	var used:Vector2i
	for c in g.sim.roads:
		if not g.sim.can_reclaim_training_road(c):used=c;break
	cell(used,KEY_1);g._process(0.);await process_frame
	assert(g.hud._road_reclaim_button.is_visible_in_tree() and g.hud._road_reclaim_button.disabled)
	assert(g.hud._objective.text.contains("На корабль"))
	for i in 200:
		assert(not g.sim.preview_training_road_reclaim(used))
	await shot("old-live-road")
	print("OLD_T03_HELP_OK ",g.hud._objective.text)
	g.queue_free();await process_frame;await process_frame;quit()

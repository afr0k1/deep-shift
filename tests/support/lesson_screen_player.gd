extends "screen_player.gd"
const Save=preload("res://game/mission_save.gd")
func launch_lesson(index:int):
	root.size=Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path()
	g=Game.instantiate(); root.add_child(g);await process_frame
	if "--earned-profile" in OS.get_cmdline_user_args():
		assert("m25" in g.completed and not "t%02d"%(index+1) in g.completed)
	else:
		assert(g.completed.is_empty() and not FileAccess.file_exists(Save.SLOT),"use an empty profile")
	for b in g.menu._content.get_children():
		if b is Button and b.text=="Обучение":
			input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu._page=="training" and index<g.menu._rows.size())
	for i in index:key(KEY_DOWN);await process_frame
	var row=g.menu._rows[index];input_click(row.get_global_rect().get_center());await process_frame
	var b=row.get_node(row.focus_neighbor_right);assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="t%02d"%(index+1))
func checkpoint():
	var sig=[g.current_id,g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers.duplicate(true),g.sim.structures.duplicate(true),g.sim.piles.duplicate(true),g.sim.vehicle_lesson().duplicate(true)]
	key(KEY_ESCAPE);await process_frame;await process_frame;assert(g.pause_menu.visible)
	input_click(g.pause_menu._save.get_global_rect().get_center());assert(Save.read_slot().mission_id==g.current_id)
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
	g.set_process(false);assert(sig==[g.current_id,g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers,g.sim.structures,g.sim.piles,g.sim.vehicle_lesson()])
	await process_frame;await process_frame;g._process(0.)
	print("LESSON_CHECKPOINT_OK ",g.current_id," ticks=",g.sim.elapsed_ticks)
func press(b:Button):
	g._process(0.);await process_frame
	assert(b.is_visible_in_tree() and not b.disabled,str(b.text)+" unavailable")
	input_click(b.get_global_rect().get_center())

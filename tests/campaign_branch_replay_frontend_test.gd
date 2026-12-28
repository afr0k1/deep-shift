extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	assert(g.completed==["m01","m02"] and g.menu._page=="home" and g.menu._continue_button.text.contains("Продолжить"))
	var old_bytes:=FileAccess.get_file_as_bytes(Save.SLOT)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	assert(g.current_id=="m02" and not g.sim.finished and not g.sim.construction_sites.is_empty())
	clock_until("cold replay: real generator finishes construction again",func():return g.sim.finished,180.)
	for i in 100:g._process(1./30.)
	assert(g.hud._victory.visible and g.hud._report_menu.text=="К списку миссий" and g.hud._report_menu.tooltip_text.is_empty())
	input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame;await process_frame
	assert(g.menu._page=="mission" and root.gui_get_focus_owner()==g.menu._rows[2] and not g.menu._rows.any(func(b):return "Новая" in b.text))
	assert(g.completed==["m01","m02"] and old_bytes==FileAccess.get_file_as_bytes(Save.SLOT))
	print("CAMPAIGN_COLD_M02_REPLAY_NO_FALSE_UNLOCKS_OR_SAVE_REPLACEMENT");quit()

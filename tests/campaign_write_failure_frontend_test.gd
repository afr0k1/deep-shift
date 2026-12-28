extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var disk:=FileAccess.get_file_as_bytes(g.SAVE_PATH);var slot:=FileAccess.get_file_as_bytes(Save.SLOT)
	if "cold" in OS.get_cmdline_user_args():
		assert(g.completed==["m01","m02"] and not g._profile_unwritten and not g.menu._profile_retry.is_visible_in_tree() and not slot.is_empty())
		await launch_row(3,true)
		assert(g.current_id=="m04" and not g.sim.finished and slot==FileAccess.get_file_as_bytes(Save.SLOT))
		print("CAMPAIGN_SAVE_RETRY_COLD_M04_ACCESS_OK");quit();return
	assert(g.completed==["m01"] and not disk.is_empty() and not slot.is_empty())
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	assert(g.current_id=="m02" and not g.sim.finished and not g.sim.construction_sites.is_empty())
	var tmp:=ProjectSettings.globalize_path(g.SAVE_PATH+(".bak" if "publish" in OS.get_cmdline_user_args() else ".tmp"))
	assert(not DirAccess.dir_exists_absolute(tmp) and not FileAccess.file_exists(tmp))
	assert(DirAccess.make_dir_absolute(tmp)==OK)
	clock_until("cold M02 generator physically finishes while progress storage is blocked",func():return g.sim.finished,180.)
	for i in 100:g._process(1./30.)
	assert(g.hud._victory.visible and g.completed==["m01","m02"] and FileAccess.get_file_as_bytes(g.SAVE_PATH)==disk and FileAccess.get_file_as_bytes(Save.SLOT)==slot)
	if "before" in OS.get_cmdline_user_args():
		var seen:Array=[]
		for n in g.hud._victory.get_children():
			if n.is_visible_in_tree() and (n is Button or n is Label):seen.append(n.text)
		assert(not seen.any(func(s):return "профиль" in s.to_lower() or "повторить запись" in s.to_lower()))
		input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame;g._confirm_quit();await process_frame
		assert(g._quit_dialog.dialog_text=="Закрыть Deep Shift?" and DirAccess.remove_absolute(tmp)==OK)
		print("CAMPAIGN_SAVE_FAILED_SILENTLY: real M02 win lives only in memory, old campaign unchanged, generic quit");quit();return
	assert(g._profile_unwritten and g.hud._profile_retry.is_visible_in_tree() and g.hud._report_menu.text=="Новые вылазки: 3")
	await check_report_layout()
	await press(g.hud._profile_retry)
	assert(g._profile_unwritten and g.hud._profile_retry.is_visible_in_tree() and disk==FileAccess.get_file_as_bytes(g.SAVE_PATH))
	var mode:String=OS.get_cmdline_user_args()[0]
	var retry:Button
	match mode:
		"report":retry=g.hud._profile_retry
		"menu","pause":
			await press(g.hud._report_menu)
			assert(g.menu._page=="mission" and g.menu._profile_retry.is_visible_in_tree())
			get_root().close_requested.emit();await process_frame
			assert(g._quit_dialog.visible and "Профиль не записан" in g._quit_dialog.dialog_text and g._quit_dialog.get_cancel_button().has_focus())
			for down in [true,false]:
				var e:=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER;e.pressed=down;g._quit_dialog.push_input(e,true)
			await process_frame;await process_frame
			assert(not g._quit_dialog.visible and g.menu._page=="mission" and g._profile_unwritten)
			if mode=="menu":
				key(KEY_ESCAPE);await process_frame
				assert(g.menu._page=="home" and g.menu._profile_retry.is_visible_in_tree());retry=g.menu._profile_retry
			else:
				await launch_row(3,true);g.set_process(false)
				assert(g.current_id=="m04" and g.hud._menu.text.contains("!") and g._profile_unwritten)
				await press(g.hud._menu)
				assert(g.pause_menu.visible and g.paused and not g.pause_menu.reading_brief)
				retry=g.pause_menu._profile_retry
		_:assert(false)
	root.size=Vector2i(800,480);await process_frame;await process_frame
	assert(retry.is_visible_in_tree() and root.get_visible_rect().encloses(retry.get_global_rect()))
	var before:int=g.sim.elapsed_ticks
	assert(DirAccess.remove_absolute(tmp)==OK)
	await press(retry)
	assert(not g._profile_unwritten and not retry.is_visible_in_tree() and before==g.sim.elapsed_ticks)
	var cfg:=ConfigFile.new();assert(cfg.load(g.SAVE_PATH)==OK and cfg.get_value("campaign","completed")==["m01","m02"])
	assert(slot==FileAccess.get_file_as_bytes(Save.SLOT) and not DirAccess.dir_exists_absolute(tmp) and not FileAccess.file_exists(tmp))
	print("CAMPAIGN_WRITE_RETRY_OK ",mode,": manual F5 unchanged; real M02 win saved; no simulated time advanced")
	quit()
func press(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;await process_frame
func check_report_layout():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	for sz in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=sz;await process_frame
		for density in ["auto","compact","large"]:
			g.hud.set_ui_scale(density);await process_frame
			var b:Button=g.hud._profile_retry;var pane:Rect2=g.hud._victory.get_global_rect()
			assert(root.get_visible_rect().encloses(pane) and pane.encloses(b.get_global_rect()) and not b.get_global_rect().intersects(g.hud._report_menu.get_global_rect()))
			assert(b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size")).x+10<b.size.x)
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame

extends SceneTree
const Menu=preload("res://game/campaign_menu.gd")
const Campaign=preload("res://missions/campaign.gd")
const Result=preload("res://game/campaign_result.gd")
func _initialize():call_deferred("go")
func click(button:Button):
	var p=button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;root.push_input(e,true)
func go():
	var m=Menu.new();root.add_child(m);await process_frame
	var done=["m01","m02","m03"]
	var unknown={"ticks":-1,"crystals":0,"delivered":1,"ore":0,"crew":2,"buildings":1,"oxygen_kind":"none","oxygen":-1,"walls":-1,"areas":-2,"ore_delivered":-1,"built":-1}
	var n:int=Result.MAX_COUNT
	var max_record={"ticks":n,"crystals":n,"delivered":n,"ore":n,"crew":256,"buildings":Result.MAX_CELLS,"oxygen_kind":"seconds","oxygen":n,"walls":Result.MAX_CELLS,"areas":Result.MAX_CELLS,"ore_delivered":n,"built":n}
	assert(Result.valid(unknown) and Result.valid(max_record))
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size;await process_frame
		m.show_campaign(Campaign.catalog(done),done,[],"mission",[],{"m01":600},{"m01":unknown,"m02":max_record})
		await process_frame
		click(m._rows[0]);await process_frame
		assert(m._last_result_button.visible and not m._last_result_button.disabled)
		key(KEY_RIGHT);await process_frame
		assert(root.gui_get_focus_owner().text=="Повторить")
		key(KEY_UP);await process_frame
		assert(root.gui_get_focus_owner()==m._last_result_button)
		key(KEY_ENTER);await process_frame;await process_frame
		assert(m._showing_result and m._last_result_body.text==Result.format_record(unknown))
		assert(m._last_result_body.text.contains("не записано") and m._last_result_body.text.contains("без тумана"))
		assert(root.get_visible_rect().encloses(m._last_result_button.get_global_rect()))
		assert(m._last_result_scroll.get_global_rect().encloses(m._last_result_body.get_global_rect()))
		assert(m._required_text_height(m._last_result_body)<=m._last_result_scroll.size.y)
		key(KEY_ESCAPE);await process_frame
		assert(not m._showing_result and m._page=="mission" and m._result_mission.id=="m01")
		click(m._rows[1]);await process_frame
		click(m._last_result_button);await process_frame;await process_frame
		assert(m._showing_result and m._last_result_body.text==Result.format_record(max_record))
		assert(m._last_result_scroll.get_global_rect().encloses(m._last_result_body.get_global_rect()))
		assert(m._required_text_height(m._last_result_body)<=m._last_result_scroll.size.y)
		click(m._last_result_button);await process_frame
		assert(not m._showing_result and m._result_mission.id=="m02")
		click(m._rows[2]);await process_frame
		assert(m._last_result_button.disabled and m._last_result_button.text=="Итог не записан")
		click(m._rows[3]);await process_frame
		assert(not m._last_result_button.visible)
		m._map();await process_frame
		click(m._rows[0]);await process_frame
		click(m._last_result_button);await process_frame
		assert(m._page=="map" and m._showing_result)
		key(KEY_ESCAPE);await process_frame
		assert(m._page=="map" and not m._showing_result and m._result_mission.id=="m01")
		print("RESULT_UI_SIZE ",size," native list/map/result, bounded and unknown; full text")
	print("RESULT_UI_OK 6/6");quit()

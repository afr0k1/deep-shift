extends SceneTree
# Baseline measurements use representative logical fullscreen shapes and
# synthetic display occlusions (not claims about any specific phone).
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const SafeArea:=preload("res://game/touch_safe_area.gd")
func _initialize()->void:call_deferred("_test")
func tap(control:Control)->void:
	var p:=control.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0;e.position=p;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events()
		await process_frame

func _test()->void:
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	var canvas:=Rect2(0,0,1280,720)
	var transform:=Transform2D(Vector2(1.5,0),Vector2(0,1.5),Vector2(20,10))
	assert(SafeArea.from_physical(canvas,transform,Rect2(110,40,1800,1020))==Rect2(60,20,1200,680))
	assert(SafeArea.from_physical(canvas,transform,Rect2())==canvas)
	assert(SafeArea.from_physical(canvas,transform,Rect2(0,0,430,1900))==canvas)
	var misses:=0
	var extras:=0
	for case in [[Vector2i(1280,720),Vector4(60,12,16,24)],[Vector2i(1600,720),Vector4(72,0,20,28)],[Vector2i(1024,600),Vector4(38,18,24,24)],[Vector2i(960,540),Vector4(32,16,20,20)]]:
		var size:Vector2i=case[0]
		var inset:Vector4=case[1]
		root.size=size
		await process_frame
		var safe:=Rect2(Vector2(inset.x,inset.y),Vector2(size)-Vector2(inset.x+inset.z,inset.y+inset.w))
		root.set_meta("deep_shift_test_safe_rect",safe)
		game._show_menu()
		await process_frame
		game._process(0.0)
		await process_frame
		var menu_in:=safe.encloses(game.menu._stage.get_global_rect())
		game.menu.mission_selected.emit("m20")
		await process_frame
		game._process(0.0)
		game.radar.show()
		game.hud._tool_page="build"
		game.hud._layout()
		await process_frame
		var corner_in:bool=safe.encloses(game.hud._head.get_global_rect()) and safe.encloses(game.hud._rail.get_global_rect()) and safe.encloses(game.hud._steering.get_global_rect()) and safe.encloses(game.radar.panel.get_global_rect())
		for button in game.hud._touch_keys.values():
			assert(safe.encloses(button.get_global_rect()))
			assert(button.get_global_rect().size.x>=46 and button.get_global_rect().size.y>=32)
			extras+=1
		assert(not game.radar.panel.get_global_rect().intersects(game.hud._flight.get_global_rect()))
		for button in game.hud._flight_buttons:
			assert(safe.encloses(button.get_global_rect()) and button.get_global_rect().size.x>=32 and button.get_global_rect().size.y>=28)
		for button in [game.radar._minus_button,game.radar._plus_button,game.radar._track_button]:
			assert(safe.encloses(button.get_global_rect()) and button.get_global_rect().size.x>=48 and button.get_global_rect().size.y>=30)
		var radar_step:int=game.radar._zoom_step
		await tap(game.radar._plus_button)
		assert(game.radar._zoom_step==radar_step+1)
		await tap(game.radar._minus_button)
		assert(game.radar._zoom_step==radar_step)
		await tap(game.hud._flight_buttons[1])
		assert(game.world.view_mode=="shoulder")
		await tap(game.hud._flight_buttons[0])
		assert(game.world.view_mode=="top")
		extras+=13
		var point:=Vector2(3.0,safe.get_center().y)
		var bad_touch:=InputEventScreenTouch.new()
		bad_touch.position=point;bad_touch.index=0;bad_touch.pressed=true
		root.push_input(bad_touch,true)
		assert(game.world._touch_rejected)
		bad_touch.pressed=false;root.push_input(bad_touch,true)
		extras+=1
		await tap(game.hud._touch_keys["touch_camera"])
		var popup:PopupMenu=game.hud._touch_camera_menu.get_popup()
		assert(popup.visible)
		await process_frame
		assert(safe.encloses(Rect2(popup.position,popup.size)))
		print("CAMERA_POPUP safe=",safe," popup=",Rect2(popup.position,popup.size)," enclosed=",safe.encloses(Rect2(popup.position,popup.size)))
		popup.hide()
		extras+=1
		game._open_pause_menu()
		await process_frame
		await process_frame
		var pause_in:=safe.encloses(game.pause_menu._resume.get_global_rect()) and safe.encloses(game.pause_menu._brief_button.get_global_rect())
		game._open_graphics()
		await process_frame
		await process_frame
		var settings_in:=safe.encloses(game.graphics_menu._apply.get_global_rect()) and safe.encloses(game.graphics_menu._quality.get_global_rect())
		print("SAFE_AREA case=",size," safe=",safe," menu=",menu_in," HUD=",corner_in," pause=",pause_in," settings=",settings_in," frame=",game.graphics_menu._frame.get_global_rect()," apply=",game.graphics_menu._apply.get_global_rect())
		misses+=int(not menu_in)+int(not corner_in)+int(not pause_in)+int(not settings_in)
		assert(not game.graphics_menu._fullscreen.visible and not game.graphics_menu._vsync.visible and not game.graphics_menu._edge_pan.visible)
		await tap(game.graphics_menu._quality)
		var quality_popup:PopupMenu=game.graphics_menu._quality.get_popup()
		assert(quality_popup.visible)
		await process_frame
		assert(safe.encloses(Rect2(quality_popup.position,quality_popup.size)))
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		print("SETTINGS_POPUP_BACK closed=",not quality_popup.visible," parent_visible=",game.graphics_menu.visible)
		assert(not quality_popup.visible and game.graphics_menu.visible)
		extras+=1
		var settings_bar:ScrollBar=game.graphics_menu._touch_scroll.get_v_scroll_bar()
		if settings_bar.max_value>settings_bar.page:
			await tap(game.graphics_menu._scroll_down)
			assert(settings_bar.value>0)
			await tap(game.graphics_menu._scroll_up)
			assert(is_zero_approx(settings_bar.value))
		else:assert(game.graphics_menu._scroll_down.disabled)
		var prefs:Dictionary=game.graphics.snapshot()
		await tap(game.graphics_menu._field_hints)
		await tap(game.graphics_menu._apply)
		assert(game.graphics.snapshot().field_hints!=prefs.field_hints)
		extras+=4
		await tap(game.graphics_menu._back)
		assert(not game.graphics_menu.visible)
		game._close_pause_menu()
		game.menu.mission_selected.emit("m18")
		await process_frame
		game._open_field_brief()
		await process_frame
		await process_frame
		var brief_bar:ScrollBar=game.pause_menu._brief_text.get_v_scroll_bar()
		assert(brief_bar.max_value>brief_bar.page and game.pause_menu.reading_brief)
		var nav:HBoxContainer=game.pause_menu._touch_brief_nav
		assert(safe.encloses(nav.get_global_rect()))
		await tap(nav.get_child(1))
		assert(brief_bar.value>0)
		await tap(nav.get_child(0))
		assert(is_zero_approx(brief_bar.value))
		await tap(game.pause_menu._resume)
		assert(not game.pause_menu.visible)
		extras+=4
	print("SAFE_AREA cases=16 misses=",misses," extras=",extras," transform=3")
	quit(0 if misses==0 else 1)

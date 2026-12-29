extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	var checks:=0
	var failures:PackedStringArray=[]
	for case in [[Vector2i(1280,720),Vector4(60,12,16,24)],[Vector2i(1600,720),Vector4(72,0,20,28)],[Vector2i(1024,600),Vector4(38,18,24,24)],[Vector2i(960,540),Vector4(32,16,20,20)],[Vector2i(1280,960),Vector4(0,24,0,48)],[Vector2i(1440,720),Vector4(18,12,50,24)]]:
		var size:Vector2i=case[0]
		var inset:Vector4=case[1]
		var safe:=Rect2(Vector2(inset.x,inset.y),Vector2(size)-Vector2(inset.x+inset.z,inset.y+inset.w))
		root.size=size
		await process_frame
		root.set_meta("deep_shift_test_safe_rect",safe)
		game._refresh_touch_safe_area()
		for id in Campaign.PLAYABLE:
			game.menu.mission_selected.emit(id)
			if game.current_id!=id:continue
			await process_frame
			game.hud.set_touch_actions("tap",false,game.world.crew_box_enabled)
			for page in ["mine","build","vehicles","vehicles_quick","vehicles_heavy"]:
				game.hud._tool_page=page
				game.hud._layout()
				var rail:Rect2=game.hud._rail.get_global_rect()
				var steering:Rect2=game.hud._steering.get_global_rect()
				var group:Rect2=game.hud._touch_group.get_global_rect()
				var bad: bool=rail.intersects(steering) or (game.hud._touch_group.visible and rail.intersects(group)) or not safe.encloses(rail)
				var buttons:Array[Control]=[]
				for k in game.hud._tools.values():
					if k[0].visible:buttons.append(k[0])
				for k in game.hud._page_buttons.values():
					if k.visible:buttons.append(k)
				if game.hud._main_recruit_button.visible:buttons.append(game.hud._main_recruit_button)
				for i in buttons.size():
					var b:Rect2=buttons[i].get_global_rect()
					if not rail.encloses(b) or b.size.y<25.0:bad=true
					for j in range(i+1,buttons.size()):
						if b.intersects(buttons[j].get_global_rect()):bad=true
				for k in game.hud._touch_keys.values():
					if not safe.encloses(k.get_global_rect()) or k.get_global_rect().size.x<46 or k.get_global_rect().size.y<32:bad=true
				checks+=1
				if bad:failures.append("%s %s %s rail=%s steering=%s group=%s"%[size,id,page,rail,steering,group])
			game.hud.menu_requested.emit()
	printerr("ANDROID_SAFE_LAYOUT checks=",checks," failures=",failures.size())
	for i in mini(20,failures.size()):printerr(failures[i])
	quit(0 if failures.is_empty() else 1)

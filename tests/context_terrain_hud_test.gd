extends SceneTree
const Hud=preload("res://game/mine_hud.gd")
const Sim=preload("res://game/mine_sim.gd")
const Campaign=preload("res://missions/campaign.gd")
func _initialize():call_deferred("go")
func click(b:Button):
	var p:=b.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new();motion.position=p;root.push_input(motion,true)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,true)
	await process_frame
func touch(button:Button):
	var p:=button.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.position=p;e.index=0;e.pressed=down
		Input.parse_input_event(e)
		await process_frame
func key(code:Key):
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down;root.push_input(e,true)
	await process_frame
func go():
	assert(Input.is_emulating_mouse_from_touch(),"Project default touch emulation is disabled")
	var hud=Hud.new();root.add_child(hud);await process_frame
	var sim=Sim.new();sim.load_mission(Campaign.mission("m02"))
	hud.configure("Тест","Цель");hud.show();hud.render(sim)
	var intents:Array=[]
	hud.terrain_card_requested.connect(func(id):intents.append(id))
	var count:=0
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			hud.set_ui_scale(density);hud.render(sim);await process_frame
			var info:Dictionary={"kind":"wall","title":"Жила энергокристаллов (13, 4)","status":"В очереди · осталось две порции","commands":[
				{"id":"drill","label":"Бурить","enabled":false,"reason":"Уже назначено действующее задание."},
				{"id":"stop_drill","label":"Отменить бурение","enabled":true,"reason":""},
				{"id":"brace","label":"Укрепить","enabled":false,"reason":"Сначала отмените существующее задание."},
				{"id":"charge","label":"Назначить заряд","enabled":false,"reason":"Нет разведанного пути или свободного обученного специалиста."}]}
			hud.set_terrain_card(info);await process_frame;await process_frame
			var card:Panel=hud._terrain_card_panel
			var rect:=card.get_global_rect()
			assert(card.is_visible_in_tree() and root.get_visible_rect().encloses(rect))
			for node in [hud._rail,hud._head,hud._foot,hud._flight,hud._steering,hud._crew_vitals_button,hud._priority,hud._inspection,hud._miner_dock,hud._rescue_notice_panel]:
				if node.is_visible_in_tree():assert(not rect.intersects(node.get_global_rect()),str([size,density,node.name,rect,node.get_global_rect()]))
			assert(hud.blocks_crew_pointer(rect.get_center()))
			assert(hud._terrain_card_buttons.drill.disabled and hud._terrain_card_reasons.drill.is_visible_in_tree() and hud._terrain_card_reasons.drill.text==info.commands[0].reason)
			assert(root.gui_get_focus_owner()==hud._terrain_card_close)
			var start:=intents.size()
			await key(KEY_TAB)
			assert(root.gui_get_focus_owner()==hud._terrain_card_buttons.stop_drill,str(root.gui_get_focus_owner()))
			await key(KEY_ENTER);assert(intents.size()==start+1 and intents[-1]=="stop_drill")
			var keep:Button=hud._terrain_card_buttons.stop_drill
			hud.set_terrain_card(info);assert(root.gui_get_focus_owner()==keep and hud._terrain_card_buttons.stop_drill==keep)
			var changed:=info.duplicate(true)
			changed.commands[1].enabled=false
			changed.commands[1].reason="Задание уже завершено."
			hud.set_terrain_card(changed);await process_frame
			assert(keep.disabled and hud._terrain_card_reasons.stop_drill.text=="Задание уже завершено." and root.gui_get_focus_owner()==hud._terrain_card_close)
			await touch(hud._terrain_card_close)
			assert(intents.size()==start+2 and intents[-1]=="close","Touch emulation did not trigger native button")
			await click(hud._terrain_card_close)
			assert(intents.size()==start+3 and intents[-1]=="close")
			hud.set_terrain_card({});assert(not card.is_visible_in_tree())
			count+=1
	print("TERRAIN_CARD_UI_OK ",count,"/18 keyboard mouse touch-emulation layout status disable reasons")
	quit()

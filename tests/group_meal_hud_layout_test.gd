extends SceneTree
# Isolated presentation fixtures only; this deliberately exercises the HUD
# contract with synthetic counts. Real group dispatch lives in frontend tests.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
var g
var presses:=0
func _initialize():call_deferred("go")
func group(total:int,ready:int,why:String):
	var h=g.hud
	h.begin_inspection_update()
	h.set_miner_inspection(-1,[],"")
	h.set_food_inspection(-1.,"unavailable")
	h.set_group_food_inspection(total,ready,why)
	h.end_inspection_update()
func native_click(b:Button):
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT;e.position=b.get_global_rect().get_center();e.global_position=e.position;e.pressed=pressed
		root.push_input(e,true)
func verify(total:int,ready:int,why:String):
	var h=g.hud
	assert(h._miner_dock.is_visible_in_tree() and h._miner_label.text=="Выбрано: %d"%total)
	assert(h._food_action.is_visible_in_tree() and h._food_action.text=="Покормить %d/%d"%[ready,total] and h._food_action.disabled==(ready==0))
	assert(not h._food_gauge.visible and h._food_label.visible==(ready==0))
	assert(why.is_empty() or h._food_action.tooltip_text.contains(why))
	if ready==0:
		assert(h._food_label.text==why and not h._food_label.get_global_rect().intersects(h._food_action.get_global_rect()))
	for b in [h._miner_shield_label,h._miner_shield_bar,h._miner_drop,h._miner_evacuation,h._belt_action,h._course_action]:assert(not b.visible)
	for item in h._miner_buttons.values():assert(not item[0].visible)
	for b in h._course_keys.values():assert(not b.visible)
	var panel:Rect2=h._miner_dock.get_global_rect()
	assert(root.get_visible_rect().grow(.25).encloses(panel))
	for child:Control in [h._miner_label,h._food_action,h._food_label]:
		if child.visible:assert(panel.grow(.2).encloses(child.get_global_rect()))
	assert(not h._miner_label.get_global_rect().intersects(h._food_action.get_global_rect()))
	for other:Control in [h._head,h._foot,h._rail,h._flight,h._steering,h._priority,h._crew_vitals_button,h._inspection,g.radar.panel]:
		if other.is_visible_in_tree():assert(not panel.intersects(other.get_global_rect()),"group panel collides "+str(other.name)+" "+str(panel)+" "+str(other.get_global_rect()))
	assert(h._food_action.get_combined_minimum_size().x<=h._food_action.size.x and h._food_action.get_combined_minimum_size().y<=h._food_action.size.y)
	assert(h.blocks_crew_pointer(h._food_action.get_global_rect().get_center()))
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m13");g.set_process(false);g._process(0.)
	var h=g.hud
	h.feed_worker_requested.connect(func():presses+=1)
	# Exercise old individual controls, then transition to group in a batch.
	h.set_miner_inspection(0,["drill"],"")
	h.set_food_inspection(.38,"ready")
	h.set_miner_shield_inspection(true,71)
	h.set_personal_courses({"driver":"ready"});h.set_belt_inspection(2,true,false)
	h.set_miner_drop_inspection(true,"ore");h.set_miner_evacuation_inspection(true,true)
	assert(h._food_gauge.is_visible_in_tree() and h._food_label.text=="Еда 38%")
	group(3,2,"Сыты: 1");verify(3,2,"Сыты: 1")
	# Group updates are batched and unchanged states skip redundant layouts.
	var draws:int=h._inspection_draws;group(3,2,"Сыты: 1");assert(draws==h._inspection_draws)
	h.begin_inspection_update();h.set_group_food_inspection(3,0,"Нет пути: 3");assert(h._food_action.text=="Покормить 2/3")
	h.end_inspection_update();assert(h._inspection_draws==draws+1);verify(3,0,"Нет пути: 3")
	native_click(h._food_action);await process_frame;assert(presses==0)
	group(3,2,"Сыты: 1");native_click(h._food_action);await process_frame;assert(presses==1)
	# Screen sizes and saved densities; expanded desk cannot overlap.
	var count:=0
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			h.set_ui_scale(density);await process_frame
			h._jobs_open=true;h._layout_priority_panel()
			group(10,8,"Сыты: 1 · Заняты: 1");verify(10,8,"Сыты: 1 · Заняты: 1")
			group(4,0,"Нет запитанной станции");verify(4,0,"Нет запитанной станции")
			group(2,2,"");verify(2,2,"")
			count+=1
	# Single, vehicle, building, empty selection and mission reset.
	h.set_miner_inspection(1,["drill"],"")
	h.set_food_inspection(.72,"full")
	assert(h._group_food_total==0 and h._food_gauge.is_visible_in_tree() and h._food_label.text=="Еда 72%" and h._food_action.text=="Сыт")
	group(3,1,"Заняты: 2");h.begin_inspection_update();h.set_group_food_inspection(0,0,"");h.set_vehicle_upgrade("small_digger",false,false);h.end_inspection_update()
	assert(not h._miner_dock.visible and h._inspection.visible and h._vehicle_info.visible)
	h.set_vehicle_upgrade("",false,false);group(3,1,"Заняты: 2")
	h.begin_inspection_update();h.set_group_food_inspection(0,0,"");h.set_site_inspection("Материалы: 1/2");h.end_inspection_update()
	assert(not h._miner_dock.visible and h._inspection.visible and h._site_material_label.visible)
	h.set_site_inspection("");group(3,1,"Заняты: 2");group(1,1,"");assert(not h._miner_dock.visible and h._group_food_total==0)
	group(3,1,"Заняты: 2");h.configure("Новая миссия","Цель")
	assert(h._group_food_total==0 and not h._miner_dock.visible and not h._food_action.visible)
	print("GROUP_MEAL_HUD_LAYOUT_OK ",count," density/window layouts ×3 states, click/disabled/batch/selection/configure, no individual gauges or overlaps");quit()

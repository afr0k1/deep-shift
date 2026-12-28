extends "res://tests/m08_store_backup_frontend_test.gd"
const BOTH:="водитель, специалист по зарядам"
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "before" in a:
		await launch_row(7,true);g.set_process(false);g._process(0.);var s=g.sim
		var b:Button=g.hud._main_recruit_button;assert(b.is_visible_in_tree() and not b.disabled)
		assert(b.get_tooltip()=="Пополнение · новый шахтёр (бесплатно).")
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains(BOTH));key(KEY_F4)
		cell(s.base,KEY_1);assert(g.hud._reinforcement_button.is_visible_in_tree() and g.hud._reinforcement_button.get_tooltip().contains("нового шахтёра"))
		await click_order();clock_until("generic new-worker label actually sends two-discipline veteran",func():return s.active_worker_count()==4,5.)
		assert(s.workers[3].get("driver",false) and s.workers[3].get("explosives_expert",false))
		print("M08_BEFORE_NO_FORECAST_AT_RAIL_PORT_OR_F4_ACTUAL_VETERAN ",[s.elapsed_ticks,s.message]);quit();return
	if "hidden" in a:
		await launch_row(0,true);g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and not g.sim.revealed.has(g.sim.base) and not g.hud._main_recruit_button.is_visible_in_tree() and g._reinforcement_forecast()=="")
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("С корабля прибудет:"));key(KEY_F4)
		print("M01_HIDDEN_DEPOT_DOES_NOT_LEAK_SHIP_OR_GLOBAL_ACTION");quit();return
	if "begin" in a or "named" in a:
		await launch_row(12 if "named" in a else 7,true);g.set_process(false);g._process(0.);var s=g.sim
		if "named" in a:
			assert(g.current_id=="m13" and g.crew_service.name_of("m06:0")=="Север")
			observe("С корабля прибудет: Север · "+BOTH+".",true);await click_order()
			clock_until("M13 real named graduate returns via the ship",func():return s.active_worker_count()==6,5.)
			assert(g._worker_names.get(5)=="Север" and s.workers[5].get("driver",false) and s.workers[5].get("explosives_expert",false))
			print("M13_REAL_NAMED_VETERAN_FORECAST_AND_ACTUAL_FROM_PRIOR_M08 ",[g._worker_names[5],g.crew_service.assigned[5]]);quit();return
		assert(g.current_id=="m08")
		cell(s.base,KEY_1);observe("С корабля прибудет: "+BOTH+".",true)
		assert(s.crystals==2 and s.ore==5 and s.rescued==0 and g.crew_service.assigned.is_empty())
		await click_order();observe("По текущей заявке: "+BOTH+".",true)
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==3 and not s.pending_reinforcement.is_empty())
		print("M08_READY_AND_PENDING_FORECAST_NO_EARLY_CREW_QUANTITY_OR_PURCHASE");quit();return
	var orig:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m08" and orig.state.workers==s.workers)
	if "archived" in a:
		assert(g.crew_service.archived and s.reinforcements_enabled and s.workers.any(func(w):return w.get("explosives_expert",false)))
		cell(s.base,KEY_1);assert(not g.hud._main_recruit_button.get_tooltip().contains("С корабля прибудет:") and not g.hud._reinforcement_button.get_tooltip().contains("С корабля прибудет:"))
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("С корабля прибудет:"));key(KEY_F4)
		print("M08_FOREIGN_NATIVE_SAVE_NO_FORECAST_OR_OTHER_CAREER_LEAK");quit();return
	if "layouts" in a:
		cell(s.base,KEY_1);var checked:=0
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;g._process(0.);observe("По текущей заявке: "+BOTH+".",true);checked+=1
		assert(checked==18);print("M08_PENDING_ROSTER_NATIVE_TOOLTIP_AND_F4_18_LAYOUTS");quit();return
	assert("arrive" in a and s.active_worker_count()==3 and not s.pending_reinforcement.is_empty());cell(s.base,KEY_1);observe("По текущей заявке: "+BOTH+".",true)
	clock_until("forecasted dual-role veteran physically arrives",func():return s.active_worker_count()==4,5.)
	assert(s.workers[3].get("driver",false) and s.workers[3].get("explosives_expert",false) and g.crew_service.assigned[3]=="m06:0")
	observe("С корабля прибудет: моряк.",true);await step_aside(3,Vector2i(5,6));assert(select_worker(3));key(KEY_ENTER);await process_frame
	assert(g._name_dialog.visible and g._name_index==3);g._name_edit.text="Север"
	for down in [true,false]:
		var k:=InputEventKey.new();k.keycode=KEY_ENTER;k.physical_keycode=KEY_ENTER;k.pressed=down;g._name_dialog.push_input(k,true)
	await process_frame;assert(not g._name_dialog.visible and g._worker_names[3]=="Север")
	cell(s.base,KEY_1);var b:Button=g.hud._reinforcement_button;assert(not b.disabled and b.is_visible_in_tree());input_click(b.get_global_rect().get_center());await process_frame
	observe("По текущей заявке: моряк.",true)
	clock_until("distinct second candidate physically arrives from building action",func():return s.active_worker_count()==5,5.)
	assert(g.crew_service.assigned[4]=="m11:0" and s.workers[4].get("sailor",false) and not s.workers[4].get("driver",false));observe("С корабля прибудет: шахтёр без специальности.",true)
	await step_aside(4,Vector2i(5,10));await click_order();clock_until("no veteran left, real new recruit arrives",func():return s.active_worker_count()==6,5.)
	assert(not g.crew_service.assigned.has(5) and Crew.qualification_mask(s.workers[5])==0 and s.rescued==0)
	cell(North,KEY_1);cell(South,KEY_1);clock_until("two discoveries",func():return s.rescued==2,45.);point(Last);clock_until("win and settle the actual renamed veteran",func():return s.finished,65.)
	assert(g.crew_service.name_of("m06:0")=="Север");print("M08_REAL_FORECAST_SEQUENCE_MATCHES_ALL_THREE_ACTUAL_ARRIVALS_AND_SETTLEMENT ",[s.crystals,s.rescued,s.oxygen_remaining]);quit()
func observe(label:String,field:bool):
	var s=g.sim;var unchanged:=[s.workers.duplicate(true),s.pending_reinforcement.duplicate(true),s.elapsed_ticks,s.ore,s.crystals,s.rescued,s.revealed.duplicate(),g.crew_service.assigned.duplicate(),g.crew_service.profile().duplicate(true)]
	var rail:Button=g.hud._main_recruit_button;var inspector:Button=g.hud._reinforcement_button
	for b:Button in [rail,inspector]:
		if not b.is_visible_in_tree():continue
		var text_value:=b.get_tooltip();assert(text_value.replace("\n"," ").contains(label),str([b.name,text_value,label]))
		var font:=b.get_theme_font("font","TooltipLabel");var px:=b.get_theme_font_size("font_size","TooltipLabel")
		for line in text_value.split("\n"):assert(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=421.)
	assert(rail.is_visible_in_tree())
	if field:
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.begins_with(label+"\n\n"));key(KEY_F4)
	assert(unchanged==[s.workers,s.pending_reinforcement,s.elapsed_ticks,s.ore,s.crystals,s.rescued,s.revealed,g.crew_service.assigned,g.crew_service.profile()])

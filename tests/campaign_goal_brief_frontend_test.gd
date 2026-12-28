extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const SIZES:=[Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "campaign" in a:
		for i in 25:
			root.size=Vector2i(1280,720);await process_frame;await launch_row(i,true);g.set_process(false);g._process(0.)
			assert(g.current_id=="m%02d"%(i+1) and not g.hud.field_objective.is_empty())
			await check_brief(true);key(KEY_ESCAPE);await process_frame;await process_frame
			var menu:Button
			for b:Button in g.pause_menu._buttons:
				if b.text=="Главное меню":menu=b;break
			assert(menu!=null and menu.is_visible_in_tree() and not g.pause_menu._brief_goal.visible)
			input_click(menu.get_global_rect().get_center());await process_frame;await process_frame;assert(g.menu.visible,str([g.current_id,menu.get_global_rect(),root.size,g.pause_menu.visible,g.pause_menu.reading_brief]))
		print("CAMPAIGN_F4_ALL_25_NATIVE_MENU_GOALS_450_LAYOUTS_OK");quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	await check_brief(true);key(KEY_SPACE);key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.paused);key(KEY_F4);assert(g.paused and not g.pause_menu.visible);key(KEY_SPACE)
	var s=g.sim
	if "water" in a:
		assert(g.current_id=="m12" and s.crystals==2 and s.delivered_crystals==6 and s.rescued==4 and g.hud.field_objective.contains("20 кристалл"))
		key(KEY_F4);assert(g.pause_menu._brief_progress.text=="На складе: 2/20 крист.\nДополнительно: найдено шахтёров — 4.");key(KEY_F4)
		clock_until("two real saved truck loads banked",func():return s.crystals==4 and s.delivered_crystals==8,30.)
		key(KEY_F4);assert(g.pause_menu._brief_progress.text.begins_with("На складе: 4/20 крист.") and not g.pause_menu._brief_progress.text.contains("8/20"));key(KEY_F4)
		print("M12_LIVE_GOAL_2_TO_4_NOT_6_TO_8; four discoveries optional")
	if "legacy" in a:
		assert(g.current_id=="m05" and s.goal==6 and not s.stored_crystal_goal)
		key(KEY_F4);assert(g.pause_menu._brief_goal.text.contains("6 кристалл") and g.pause_menu._brief_progress.text=="Доставлено: 4/6 крист.");key(KEY_F4)
		print("M05_LEGACY_GOAL_ACTUAL_FOUR_OF_SIX_NOT_NEW_FIVE")
	quit()
func check_brief(all_layouts:bool):
	var s=g.sim;var state:=[s.elapsed_ticks,s.workers.duplicate(true),s.revealed.duplicate(),s.piles.duplicate(true),s.queued.duplicate(true),s.oxygen_remaining,s.crystals,s.delivered_crystals,s.rescued,s.water_rescued]
	key(KEY_F4);assert(g.pause_menu.visible and g.pause_menu.reading_brief and g.paused)
	var goal:Label=g.pause_menu._brief_goal;var progress:Label=g.pause_menu._brief_progress;var detail:RichTextLabel=g.pause_menu._brief_text
	assert(goal.text=="Цель: "+g.hud.field_objective and not detail.text.is_empty())
	if s.goal>0:assert(progress.text.contains(("На складе: %d/%d" % [s.crystals,s.goal]) if s.stored_crystal_goal else ("Доставлено: %d/%d" % [s.delivered_crystals,s.goal])))
	if s.rescue_goal>0:assert(progress.text.contains("Найдено: %d/%d." % [s.rescued,s.rescue_goal]))
	if s.water_rescue_goal>0:assert(progress.text.contains("Переправлено: %d/%d." % [s.water_rescued,s.water_rescue_goal]))
	assert(progress.text.contains("Дополнительно:")== (g.current_id in ["m11","m12","m19"] and s.rescued>0 and s.rescue_goal==0 and s.water_rescue_goal==0))
	for size in (SIZES if all_layouts else [Vector2i(800,480)]):
		root.size=size
		for scale_type in (["compact","auto","large"] if all_layouts else ["auto"]):
			g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
			var prev:Rect2=g.pause_menu._mission.get_global_rect()
			for c:Control in [goal,progress,detail,g.pause_menu._resume]:
				if not c.visible:continue
				var box:=c.get_global_rect();assert(root.get_visible_rect().grow(.7).encloses(box) and prev.end.y<=box.position.y+.7,str([g.current_id,size,c.name,prev,box]));prev=box
				if c is Label:assert(c.get_visible_line_count()==c.get_line_count() and not c.clip_text)
			assert(g.pause_menu._resume.has_focus())
	var scroll:=detail.get_v_scroll_bar()
	if scroll.max_value>scroll.page+1:
		for j in 35:key(KEY_PAGEDOWN)
		assert(scroll.value+scroll.page>=scroll.max_value-1.)
		for j in 35:key(KEY_PAGEUP)
		assert(scroll.value==0)
	for j in 40:g._process(1./30.)
	assert(state==[s.elapsed_ticks,s.workers,s.revealed,s.piles,s.queued,s.oxygen_remaining,s.crystals,s.delivered_crystals,s.rescued,s.water_rescued])
	key(KEY_F4);assert(not g.pause_menu.visible and not g.paused)
	print("GOAL_CARD ",g.current_id," fresh/restore=",g.hud.field_objective," | ",progress.text.replace("\n"," / "))

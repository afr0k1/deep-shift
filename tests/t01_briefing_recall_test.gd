extends "res://tests/t01_t03_first_shift_screen.gd"
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(800,480) if args.has("800") else (Vector2i(1280,720) if args.has("1280") else Vector2i(960,600))
	captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	await open_training(0)
	if args.has("large"):g.hud.set_ui_scale("large");g._process(0.)
	var status:Label=g.hud._status
	var needed:float=status.get_theme_font("font").get_string_size(status.text,HORIZONTAL_ALIGNMENT_LEFT,-1,status.get_theme_font_size("font_size")).x
	var before:=args.has("before")
	print("FIELD_TEXT size=",root.size," need=",needed," width=",status.size.x," text=",status.text)
	if before:assert(needed>status.size.x);await shot("initial");quit();return
	assert(status.text.contains("золотая метка") and needed<=status.size.x)
	await shot("initial")
	var state=[g.sim.elapsed_ticks,g.sim.revealed.duplicate(true),g.sim.workers.duplicate(true)]
	key(KEY_F4);assert(g.pause_menu.visible and g.pause_menu.reading_brief and g.paused);await process_frame;await process_frame
	var detail:RichTextLabel=g.pause_menu._brief_text
	assert(detail.text==Campaign.mission("t01").briefing and detail.get_content_height()<=detail.size.y and g.pause_menu._resume.has_focus())
	for i in 45:g._process(1./30.)
	assert([g.sim.elapsed_ticks,g.sim.revealed,g.sim.workers]==state)
	await shot("full")
	# Stress the reader independently with the longest genuine authored briefing.
	var longest: String = Campaign.mission("t04").briefing
	for n in range(1,26):
		var candidate: String = str(Campaign.mission("m%02d"%n).get("briefing",""))
		if candidate.length()>longest.length():longest=candidate
	g.pause_menu.show_brief(longest);await process_frame;await process_frame
	var bar:=detail.get_v_scroll_bar()
	assert(longest.length()>500 and bar.max_value>bar.page)
	key(KEY_PAGEDOWN);assert(bar.value>0)
	key(KEY_PAGEUP);assert(bar.value==0)
	assert(get_root().get_visible_rect().encloses(g.pause_menu._resume.get_global_rect()))
	g.pause_menu.show_brief(Campaign.mission("t01").briefing)
	key(KEY_ENTER);await process_frame;assert(not g.pause_menu.visible and not g.paused)
	select_worker();g._process(0.);assert(g.hud._objective.text.contains("ПКМ"))
	input_click(g.hud._menu.get_global_rect().get_center());await process_frame;await process_frame
	assert(g.pause_menu.visible and not g.pause_menu.reading_brief)
	input_click(g.pause_menu._brief_button.get_global_rect().get_center());assert(g.pause_menu.reading_brief)
	key(KEY_ESCAPE);assert(not g.pause_menu.visible and not g.paused)
	key(KEY_ESCAPE);assert(g.pause_menu.visible)
	input_click(g.pause_menu._restart.get_global_rect().get_center());assert(g.pause_menu.confirming_restart)
	key(KEY_F4);assert(g.pause_menu.confirming_restart and not g.pause_menu.reading_brief)
	key(KEY_ESCAPE);key(KEY_ESCAPE);assert(not g.pause_menu.visible)
	key(KEY_F10);assert(g.graphics_menu.visible);key(KEY_F4);assert(g.graphics_menu.visible and not g.pause_menu.visible);key(KEY_ESCAPE)
	key(KEY_SPACE);assert(g.paused);key(KEY_F4);assert(g.pause_menu.reading_brief);key(KEY_F4);assert(not g.pause_menu.visible and g.paused);key(KEY_SPACE)
	var dest:=screen_cell(Vector2i(6,2));btn(MOUSE_BUTTON_RIGHT,dest,true);btn(MOUSE_BUTTON_RIGHT,dest,false)
	clock_until("rally after briefing",func():return g.sim.move_goal_reached,30.)
	cell(Vector2i(4,1),KEY_1);clock_until("one physical delivery",func():return g.sim.finished and g.sim.delivered_crystals==1,60.)
	key(KEY_F4);assert(not g.pause_menu.visible)
	print("T01_BRIEFING_RECALL_OK size=",root.size," large=",args.has("large")," full_lines=",detail.get_line_count()," width_margin=",status.size.x-needed)
	g.queue_free();await process_frame;await process_frame;quit()

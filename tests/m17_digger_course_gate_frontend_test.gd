extends "res://tests/m17_paid_seam_digger_frontend_test.gd"
# The historical combined-order shortcut teleports a crewed vehicle. An
# untrained neighbour cannot spend the payment and become a driver by magic.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var old:bool="old" in OS.get_cmdline_user_args()
	if "fresh" in OS.get_cmdline_user_args():await launch_row(16,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m17" and s.resource_priority.get("staged_digger",false)==not old and s.workers.all(func(w):return not w.get("driver",false) and w.vehicle==""))
	if "fresh" in OS.get_cmdline_user_args():
		point(PLANT,KEY_3);assert(s.structures.get(PLANT,{}).get("powered",false))
		clock_until("natural floor crystal intake",func():return s.crystals>=3 and s.workers.all(func(w):return w.state=="idle"),38.)
		point(PAD,KEY_4);assert(s.structures.get(PAD,{}).get("kind","")=="teleport_pad" and s.structures[PAD].powered)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.structures[PAD].powered and slot.state.workers.all(func(w):return w.vehicle=="" and not w.get("driver",false)))
		print("M17_DIGGER_COURSE_BEFORE_OK ",s.elapsed_ticks," stock ",s.ore,"/",s.crystals);quit();return
	var at_tick:int=s.elapsed_ticks
	key(KEY_F4);assert(g.paused and g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("в виде из кабины")==not old)
	key(KEY_F4);assert(not g.paused and s.elapsed_ticks==at_tick)
	var before:Array=[s.ore,s.crystals,s.elapsed_ticks,s.workers.duplicate(true)]
	point(PAD,KEY_6)
	if old:
		assert(s.ore==before[0]-2 and s.crystals==before[1]-1)
		clock_until("historical driverless combined shortcut",func():return s.workers.any(func(w):return w.vehicle=="small_digger"),12.)
		var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_digger");assert(not s.workers[i].get("driver",false))
		print("M17_DIGGER_COURSE_LEGACY_OK older paid untrained combination remains available for regular work (not a seam)");quit();return
	assert(before==[s.ore,s.crystals,s.elapsed_ticks,s.workers] and s.message.contains("водитель"))
	g._process(0.);assert(g.hud._status.text.contains("водитель"))
	print("M17_DIGGER_COURSE_GATE_OK powered paid-capable pad; no qualified crew -> visible reason, no charge/boarding/auto training, stock ",s.ore,"/",s.crystals);quit()

extends "res://tests/m23_carried_repellent_frontend_test.gd"
# Read the ordinary active field slot. Camera, orders and F5 use native controls.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim
	if "arm" in OS.get_cmdline_user_args():
		assert(g.current_id=="m23" and s.elapsed_ticks==Save.read_slot().state.elapsed_ticks and s.workers.filter(func(w):return w.state=="digging").size()>=2)
		await place_at(GUARD,STAND);assert(s.workers[GUARD].state=="sonic_place" and s.slug_drains.is_empty())
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_FIELD_MIX_ARMED_NATIVE_F5 ",[s.elapsed_ticks,s.workers[GUARD].state]);quit();return
	assert(g.current_id=="m23" and s.crystals==11 and s.defense_alert_active and s.workers[GUARD].cell==STAND)
	print("M23_PULSE_PREP starting actual workers ",s.workers.map(func(w):return [w.cell,w.state,w.target])," seams ",s.revealed.keys().filter(func(p):return s.cells[p] in ["crystal","wall","ore"]))
	var works:Array=[]
	for p:Vector2i in [Vector2i(6,6),Vector2i(2,10),Vector2i(7,10),Vector2i(8,10),Vector2i(4,11),Vector2i(10,6)]:
		if s.cells.get(p) in ["crystal","wall","ore"] and s.revealed.has(p) and not s.queued.has(p):
			key(KEY_1);await click_map(p);if s.queued.has(p):works.append(p)
	print("M23_PULSE_PREP new normal orders ",works)
	clock_until("two actual drillers working while first real slug is still inside northern approach",func():return s.workers.filter(func(w):return w.state=="digging" and w.progress>0.).size()>=2,4.)
	var m:int=s.monsters.find_custom(func(mon):return mon.kind=="slug" and mon.state=="roaming" and mon.cell.distance_squared_to(STAND)<=4)
	assert(m>=0 and s.slug_drains.is_empty())
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers and slot.state.monsters==s.monsters)
	print("M23_LIVE_PULSE_MIX_READY ",[s.elapsed_ticks,s.workers.map(func(w):return [w.cell,w.state,w.target]),s.monsters[m].cell]);quit()

extends "res://tests/m25_eastern_rock_patrol_frontend_test.gd"
# Both seeds are ordinary native F5 from the same real convoy; only alarm differs.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args();var slot:=Save.read_slot()
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m25" and slot.state.workers==s.workers and slot.state.monsters==s.monsters and slot.state.elapsed_ticks==s.elapsed_ticks and not s.failed and not s.finished and not s.auto_collect)
	assert(s.resource_priority.finale_cavern_patrol and local_153().size()==5 and counts()==[2,3,2,3] and s.crystals==0 and s.active_worker_count()==10)
	var ids:=drivers_153();assert(ids.size()==5 and people_153().all(func(w):return w.vehicle_paid_crystals==2 and w.driver and w.independent_driver))
	await alert_153("on" in a)
	for j in 4:await foot_order_153(j+6,GUARD_DEST[j])
	var targets:=[FLOOR[0],FLOOR[0],FLOOR[1],FLOOR[2],FLOOR[3]]
	for j in 5:await load_one(ids[j],targets[j])
	assert(s.elapsed_ticks==slot.state.elapsed_ticks and s.monsters==slot.state.monsters and s.piles==slot.state.piles and s.defense_alert_active==("on" in a))
	save_153();print("M25_AUDIO_NATIVE_ORDERED_FIVE_TRUCKS_FOUR_GUARDS_F5 ",[s.elapsed_ticks,s.defense_alert_active,s.workers.map(func(w):return [w.cell,w.state,w.target])]);quit()

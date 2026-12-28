extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
# Start at the native F5 in the existing unprotected Frozen Frenzy escort.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m09" and not s.auto_collect)
	if "drop" in a:
		var carrying:int=s.workers.find_custom(func(w):return w.state=="hauling" and w.cargo=="crystal");assert(carrying>=0)
		await route_to(0,ESCAPE)
		clock_until("ice scares the real carrier",func():return s.monsters[0].has("ice_loose_target"),30.)
		var p:Vector2i=s.monsters[0].ice_loose_target
		assert(s.piles[p].crystal==1 and s.workers[carrying].cargo.is_empty() and not s._paused_piles.has(p))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters and slot.state.piles==s.piles)
		print("M09_DROPPED_CRYSTAL_RISK_F5 t=",s.elapsed_ticks," p=",p," mon=",s.monsters[0]," miners=",s.workers.map(func(w):return [w.cell,w.state]));quit();return
	var p:Vector2i=s.monsters[0].ice_loose_target
	var old:bool="old" in a
	assert(s.resource_priority.has("ice_pickup_watch")!=old)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("личный приказ выбранному шахтёру")!=old);key(KEY_F4)
	if "personal" in a:
		assert(s.ice_watches_crystal(p) and s.workers[0].state=="idle")
		await shift_pick(0,p);steps(5);assert(s.workers[0].state=="collecting" and s.workers[0].get("personal_pickup",false) and s.workers[0].pile_cell==p and s.piles[p].crystal==1)
		key(KEY_F5);assert(Save.read_slot().state.workers[0].personal_pickup);print("M09_EXPLICIT_RISK_ORDER_RETAINED t=",s.elapsed_ticks);quit();return
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree() and not s.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.);assert(s.auto_collect)
	var old_bank:int=s.crystals;var old_mining:int=s.delivered_crystals;var start:int=s.elapsed_ticks
	for n in 10:
		if not s.piles.has(p):break
		if s.elapsed_ticks>start:
			var claim:bool=s.workers.any(func(w):return w.state=="collecting" and w.pile_cell==p)
			assert(claim==old and (s._available_pile(p).crystal==0)==old)
		steps(1)
	if old:
		assert(s.workers[0].state=="collecting" and s.workers[0].pile_cell==p)
		print("M09_OLD_PEDESTRIAN_CHASE_OK t=",s.elapsed_ticks," claimed=",p);quit();return
	assert(s.ice_watches_crystal(p) and not s.workers.any(func(w):return w.state=="collecting" and w.pile_cell==p))
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
	var bad:=slot.duplicate(true);bad.state.resource_priority.ice_pickup_watch=1;assert(Save._prepare(bad).is_empty())
	clock_until("ice actually takes the contested loose crystal",func():return s.monsters[0].has("ice_meal_remaining"),4.)
	assert(not s.piles.has(p) and s.crystals==old_bank and s.delivered_crystals==old_mining and not s.finished and not s.monsters[0].repelled)
	print("M09_AUTO_FOOT_WAITS_REAL_ICE_MEAL_OK no false pickup; bank=",s.crystals," mined=",s.delivered_crystals," tick=",s.elapsed_ticks);quit()

extends "res://tests/m20_eastern_contact_frontend_test.gd"

func walk_to(p:Vector2i):
	var w:Dictionary=g.sim.workers[0]
	key(KEY_F1);key(KEY_1)
	g.world.focus_cell(w.cell,8.,-.7);g.world.render(g.sim,0.);assert(click_worker_pixel(0))
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):right_click(at);return
	assert(false,str(p))

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[0]
	assert(g.current_id=="m20" and s.resource_priority.get("gauntlet_east_contact")==true and s.monsters.size()==1)
	var m:Dictionary=s.monsters[0];var events:Array=[];s.rock_miner_tossed.connect(func(who,ix,o,l):events.append([who,ix,o,l]))
	assert(m.state=="roaming" and m.cell==DEN and not s.classic_store_strike())
	key(KEY_F4);var brief:String=g.pause_menu._brief_text.text;assert(brief.contains("Пока перемычки к ней целы") and brief.contains("обойдите его стороной")==("old" not in a));key(KEY_F4)
	if "approach" in a:
		walk_to(Vector2i(16,5));clock_until("safe northwest approach",func():return w.cell==Vector2i(16,5) and w.state=="idle",35.)
		walk_to(Vector2i(20,5));clock_until("passing parallel a full tile away is safe",func():return w.cell==Vector2i(20,5) and w.state=="idle",15.)
		walk_to(Vector2i(16,5));clock_until("return via that same safe lane",func():return w.cell==Vector2i(16,5) and w.state=="idle",15.)
		assert(events.is_empty() and m.cell==DEN)
		walk_to(Vector2i(16,6));clock_until("line up a direct crossing",func():return w.cell==Vector2i(16,6) and w.state=="idle",10.)
		walk_to(Vector2i(20,6));clock_until("walking towards the actual stationary rock",func():return w.pos.x>17.15 and w.pos.y==6. and w.state=="direct_move",12.)
		assert(events.is_empty() and w.pos.distance_to(m.pos)>.42 and w.stun==0.);key(KEY_F5);assert(Save.read_slot().state.workers[0]==w)
		print("M20_FOOT_APPROACH_SAVED old=","old" in a," pos=",w.pos," at=",m.pos," t=",s.elapsed_ticks);quit();return
	if "recover" in a or "mounted" in a:
		assert(w.stun>0. and m.has("toss_recovery") and w.state=="idle");var tile:Vector2i=w.cell
		clock_until("cold recovery without replay",func():return w.stun<=0. and not m.has("toss_recovery"),5.)
		assert(w.cell==tile and events.is_empty() and not g._threat_notices.has("monster"))
		if "mounted" in a:
			var p:=hull("small_digger");assert(p==Vector2i(9,14))
			key(KEY_1);g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(0))
			var selected:=false
			for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
				g.world.focus_cell(p,8.,yaw);g.world.render(s,0.)
				if select_empty(p):selected=true;break
			assert(selected);await process_frame;var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled,str([b.text,b.visible,b.disabled]))
			input_click(b.get_global_rect().get_center());await process_frame
			clock_until("same scout physically boards found Small Digger",func():return w.vehicle=="small_digger" and w.state=="idle",35.)
			await drive(0,Vector2i(16,6));pick(0)
			var commanded:=false
			for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
				g.world.focus_cell(Vector2i(20,6),8.,yaw);g.world.render(s,0.);var at:=screen_cell(Vector2i(20,6))
				if at.is_finite() and not g.world._is_crew_pointer_blocked(at):right_click(at);commanded=true;break
			assert(commanded and w.state=="direct_move")
			clock_until("mounted rig actually crosses the rock's centerline",func():return w.pos.distance_to(m.pos)<.11,14.)
			assert(w.vehicle=="small_digger" and w.state=="direct_move" and w.stun==0. and events.is_empty());var near:float=w.pos.distance_to(m.pos)
			clock_until("driver exits on the other side without a pedestrian toss",func():return w.cell==Vector2i(20,6) and w.state=="idle",12.)
			assert(w.vehicle=="small_digger" and events.is_empty() and s.active_worker_count()==1);print("M20_MOUNTED_SAME_PASS_OK clearance=",near," end=",w.cell," t=",s.elapsed_ticks);quit();return
		await point_lake(Vector2i(21,14),KEY_1);clock_until("recovered scout excavates final western gate",func():return s.cells[Vector2i(21,14)] in ["rubble","floor"],50.)
		walk_to(Vector2i(22,16));clock_until("recovered scout finds southern ford",func():return s.revealed.has(Vector2i(23,17)),35.)
		await point_lake(Vector2i(23,17),KEY_1);clock_until("recovered scout physically reaches headquarters",func():return s.finished and s.recovered_hq,75.)
		assert(w.cell==s.hq_cell and not w.vehicle and not s.failed and s.active_worker_count()==2 and s.oxygen_remaining>0. and events.is_empty() and g.hud._victory.visible)
		print("M20_FOOT_COLD_GET_UP_AND_WIN_OK from=",tile," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert(w.state=="direct_move" and w.pos.x>17.15 and w.pos.x<17.5)
	if "old" in a:
		clock_until("old direct walking order crosses the same stationary monster",func():return w.cell==Vector2i(20,6) and w.state=="idle",12.)
		assert(events.is_empty() and w.stun==0. and m.pos==Vector2(DEN));print("M20_PRIOR_DIRECT_CROSSING_NO_TOSS t=",s.elapsed_ticks);quit();return
	clock_until("real direct contact interrupts the crossing",func():return not events.is_empty(),8.)
	var e:Array=events[0];assert(events.size()==1 and e[0]==0 and e[1]==0 and e[2].distance_to(m.pos)<=.42 and e[3]==w.cell and w.pos==Vector2(w.cell) and s.cells[w.cell]=="floor" and s.revealed.has(w.cell) and w.cell!=DEN and not s.structures.has(w.cell))
	assert(w.state=="idle" and w.stun>0. and not w.vehicle and not w.cargo and m.toss_recovery>0. and s.crystals==0 and s.active_worker_count()==1 and not s.recovered_hq)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[0]==w and slot.state.monsters[0]==m)
	for issue in ["marker","early","non_bool","duration"]:
		var edit:=slot.duplicate(true)
		match issue:
			"marker":edit.state.resource_priority.erase("gauntlet_foot_contact")
			"early":edit.state.resource_priority.erase("gauntlet_east_contact")
			"non_bool":edit.state.resource_priority.gauntlet_foot_contact=1
			"duration":edit.state.monsters[0].toss_recovery=9.
		assert(Save._prepare(edit).is_empty(),issue)
	print("M20_FOOT_REAL_CONTACT_OK origin=",e[2]," safe_landing=",w.cell," recovery=",m.toss_recovery," t=",s.elapsed_ticks);quit()

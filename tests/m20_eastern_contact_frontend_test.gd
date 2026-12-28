extends "res://tests/m22_light_freight_frontend_test.gd"
const FIRST:=Vector2i(7,14)
const EAST_SOFT:=Vector2i(14,4)
const EAST_HARD:=Vector2i(14,14)
const DEN:=Vector2i(18,6)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(19,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m20" and s.goal==0 and s.hq_cell==s.base and not s.recovered_hq)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Пока перемычки к ней целы")==("old" not in a));key(KEY_F4)
	if "fresh" in a:
		assert(s.workers.size()==1 and s.workers[0].vehicle=="hover_scout" and s.oxygen_remaining==105.)
		clock_until("wait without issuing an order beyond the historical first roaming tick",func():return s.elapsed_ticks>=540,40.)
	if "old" in a:
		assert(s.cells[FIRST]=="wall" and not s.revealed.has(DEN) and not s.resource_priority.has("gauntlet_east_contact") and s.monsters.size()==1 and s.monsters[0].kind=="rock" and s.monsters[0].state=="roaming")
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters);print("M20_HISTORIC_ROAMING_BEFORE_FIRST_WALL tick=",s.elapsed_ticks," old rock=",s.monsters[0].cell," air=",s.oxygen_remaining);quit();return
	assert(s.resource_priority.has("gauntlet_east_contact"))
	if "fresh" in a:
		assert(s.cells[FIRST]=="wall" and not s.revealed.has(DEN) and s.resource_priority.gauntlet_east_contact==false and s.monsters.is_empty() and not g._threat_notices.has("monster"))
		var tick:int=s.elapsed_ticks;key(KEY_SPACE)
		for n in 45:g._process(1./30.)
		assert(s.elapsed_ticks==tick and s.monsters.is_empty());key(KEY_SPACE);key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters.is_empty())
		for issue in ["active","missing","wrong_gate","wrong_type"]:
			var edit:=slot.duplicate(true);var q:Dictionary=edit.state
			match issue:
				"active":q.resource_priority.gauntlet_east_contact=true
				"missing":q.resource_priority.erase("gauntlet_east_contact")
				"wrong_gate":q.cells[EAST_HARD]="floor"
				"wrong_type":q.resource_priority.gauntlet_east_contact=1
			assert(Save._prepare(edit).is_empty(),issue)
		print("M20_DELAYED_WEST_NO_VISIBLE_OR_HIDDEN_ATTACKER t=",tick," air=",s.oxygen_remaining);quit();return
	if "loss" in a:
		assert(s.monsters.is_empty());clock_until("original finite air expires with the eastern chamber unopened",func():return s.failed,145.)
		assert(s.elapsed_ticks==3150 and s.monsters.is_empty() and not s.recovered_hq and not g._threat_notices.has("monster") and s.cells[FIRST]=="wall")
		print("M20_NO_ORDER_LOSS_STILL_3150_ZERO_MONSTERS");quit();return
	var w:Dictionary=s.workers[0]
	if "partial" in a:
		pick(0);var dismount:Button=g.hud._parking_action;assert(dismount.is_visible_in_tree() and not dismount.disabled);input_click(dismount.get_global_rect().get_center());await process_frame
		assert(w.vehicle=="");await point_lake(FIRST,KEY_1)
		clock_until("first western wall exposes actual parked Small Digger, not the monster",func():return s.cells[FIRST] in ["floor","rubble"] and s.parked_vehicles.has(Vector2i(9,14)) and s.revealed.has(EAST_SOFT),45.)
		assert(s.monsters.is_empty() and not s.revealed.has(DEN));await point_lake(EAST_SOFT,KEY_1)
		clock_until("voluntary eastward drill is partly complete",func():return w.state=="digging" and w.target==EAST_SOFT and w.progress>.2,65.)
		assert(s.cells[EAST_SOFT]=="wall" and s.monsters.is_empty() and not g._threat_notices.has("monster"));key(KEY_F5);assert(Save.read_slot().state.workers[0]==w)
		print("M20_EAST_PARTIAL_F5 t=",s.elapsed_ticks," progress=",w.progress);quit();return
	if "breach" in a:
		assert(w.state=="digging" and s.monsters.is_empty() and w.progress>.2 and s.cells[EAST_SOFT]=="wall")
		await point_lake(EAST_SOFT,KEY_1);assert(not s.queued.has(EAST_SOFT) and s.monsters.is_empty());var start:int=s.elapsed_ticks
		clock_until("cancelled wall stays sealed, no premature radio or actor",func():return s.elapsed_ticks-start>=60,5.)
		assert(s.cells[EAST_SOFT]=="wall" and s.monsters.is_empty());await point_lake(EAST_SOFT,KEY_1)
		clock_until("real eastern opening arms the single rock at its authored den",func():return s.resource_priority.gauntlet_east_contact==true,55.)
		assert(s.cells[EAST_SOFT] in ["floor","rubble"] and s.monsters.size()==1 and s.monsters[0].state=="warning" and s.monsters[0].warning==0 and s.monsters[0].den==DEN and not g._threat_notices.has("monster"),str([s.monsters,g._threat_notices]))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters)
		for fault in ["missing","two","den","closed"]:
			var edit:=slot.duplicate(true)
			match fault:
				"missing":edit.state.monsters.clear()
				"two":edit.state.monsters.append(edit.state.monsters[0].duplicate())
				"den":edit.state.monsters[0].den=Vector2i(17,6)
				"closed":edit.state.resource_priority.gauntlet_east_contact=false
			assert(Save._prepare(edit).is_empty(),fault)
		print("M20_PHYSICAL_EAST_BREACH_F5 warning ready, exactly one, t=",s.elapsed_ticks);quit();return
	if "roam" in a:
		assert(s.monsters.size()==1 and s.monsters[0].state=="warning" and not g._threat_notices.has("monster"))
		var calls:Array=[];var audio_cues:Array=[]
		s.threat_dispatch.connect(func(kind,where,creature,actor):if creature=="rock":calls.append([kind,where,actor.den]))
		s.creature_audio_event.connect(func(c,p):if c=="monster_roar":audio_cues.append(p))
		clock_until("first actual roar and one player-visible dispatch on cold continuation",func():return s.monsters[0].state=="roaming" and g._threat_notices.has("monster"),10.)
		assert(s.revealed.has(DEN) and calls==[["monster",DEN,DEN]] and audio_cues==[DEN] and g._threat_notices.monster.count==1 and g._threat_notices.monster.site==DEN)
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters);print("M20_SINGLE_EAST_MONSTER_RADIO_AND_EVENT t=",s.elapsed_ticks," site=",DEN);quit();return
	assert("win" in a)
	var calls:Array=[];s.threat_dispatch.connect(func(kind,where,creature,_actor):if creature=="rock":calls.append([kind,where]))
	assert(s.monsters.size()==1 and s.monsters[0].state=="roaming" and not g._threat_notices.has("monster"))
	await point_lake(Vector2i(21,14),KEY_1);clock_until("west bank of final water revealed",func():return s.cells[Vector2i(21,14)] in ["rubble","floor"],50.)
	var i:=0;key(KEY_F1);key(KEY_1);g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(i))
	var far:=Vector2i(22,16);var ok:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(far,8.,yaw);g.world.render(s,0.);var at:=screen_cell(far)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):right_click(at);ok=true;break
	assert(ok);clock_until("foot scout surveys southern ford",func():return s.revealed.has(Vector2i(23,17)),60.)
	await point_lake(Vector2i(23,17),KEY_1);clock_until("real headquarters reached without a second emergence",func():return s.finished and s.recovered_hq,80.)
	assert(not s.failed and s.active_worker_count()==2 and s.oxygen_remaining>0. and calls.is_empty() and s.monsters.size()==1 and g.hud._victory.visible)
	print("M20_LATE_FOOT_HQ_OK after deliberately holding before eastern cave, two people, no replay, air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()

extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
func go():
	var a:=OS.get_cmdline_user_args()
	var historical_lava:bool="lava" in a and "fresh" in a
	if historical_lava:
		# The two formerly simultaneous hidden actors remain a real #83
		# compatibility case. Fresh M14 now waits for physical crossings.
		var file:=FileAccess.open(Save.SLOT,FileAccess.WRITE)
		file.store_buffer(FileAccess.get_file_as_bytes("res://tests/fixtures/pre-passage-lava-m14.rrs"));file.close()
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	if "fresh" in a and not historical_lava:await launch_row(8,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	var baseline:bool="baseline" in a;var lava:bool="lava" in a
	assert(g.current_id==("m14" if lava else "m09"))
	var actor:Dictionary=s.monsters[0];var events:Array=[]
	var dispatch:=func(kind,p,creature,_actor):events.append([kind,p,creature,g.sim.revealed.has(p)])
	s.threat_dispatch.connect(dispatch)
	if "fresh" in a:
		var oldtip:String=g.hud._status.text
		assert(not s.revealed.has(actor.den) and actor.state=="warning" and not g.hud._rescue_notice_badge.visible)
		clock_until("unobserved actual emergence",func():return s.monsters.all(func(m):return m.state=="roaming"),35.)
		assert(not s.revealed.has(actor.den) and events.size()==(2 if lava else 1) and events.all(func(e):return not e[3]) and not g._threat_notices.has("monster"))
		print("HIDDEN_HUD_AT_EMERGENCE ",a," t=",s.elapsed_ticks," old=",oldtip," now=",g.hud._status.text," tooltip=",g.hud._status.tooltip_text," unseen=",g._threat_notice_pending.size())
		assert(g.hud._status.text.contains("вышел из укрытия")==baseline and g.hud._status.tooltip_text.contains("вышел из укрытия")==baseline)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters)
		if not baseline:
			assert(slot.pending_contacts==([0,1] if lava else [0]))
			for invalid in ["bad_index","repeat","inactive","seen","string","empty","wrong_primitive"]:
				var z:=slot.duplicate(true)
				match invalid:
					"bad_index":z.pending_contacts=[z.state.monsters.size()]
					"repeat":z.pending_contacts=[0,0]
					"inactive":z.state.monsters[0].state="warning"
					"seen":z.state.revealed[Vector2i(z.state.monsters[0].pos.round())]=true
					"string":z.pending_contacts=["0"]
					"empty":z.pending_contacts=[]
					"wrong_primitive":z.pending_contacts=true
				assert(Save._prepare(z).is_empty(),invalid)
		print("HIDDEN_EMERGENCE_F5 ",a," saved pending=",slot.get("pending_contacts",[]));quit();return
	if "read" in a:
		assert(not Save.read_slot().has("pending_contacts") and g._threat_notice_pending.is_empty() and not g.hud._rescue_notice_badge.visible)
		assert(s.revealed.has(actor.cell));steps(8)
		assert(g._threat_notices.is_empty() and events.is_empty())
		print("HIDDEN_READ_COLD_NO_REPLAY ",a," contact still surveyed, no old marker or signal");quit();return
	if lava:
		assert(g._threat_notice_pending.size()==2 and s.monsters.all(func(m):return not s.revealed.has(Vector2i(Vector2(m.pos).round()))))
		var tick:int=s.elapsed_ticks;key(KEY_SPACE);steps(60);assert(s.elapsed_ticks==tick and not g.hud._rescue_notice_badge.visible);key(KEY_SPACE)
		for p in [Vector2i(4,12),Vector2i(10,13)]:
			key(KEY_1);await click_map(p)
			clock_until("natural late M14 exit "+str(p),func():return s.cells[p] in ["floor","rubble"],35.)
		assert(g._threat_notices.is_empty() and g._threat_notice_pending.size()==2 and s.monsters.all(func(m):return s.revealed.has(m.den) and not s.revealed.has(Vector2i(Vector2(m.pos).round()))))
		var snapshots:Array=[];var previous:=0
		await click_map(Vector2i(19,13))
		for q in 1400:
			steps(1)
			var n:int=g._threat_notices.get("monster",{}).get("count",0)
			if n>previous:
				var site:Vector2i=g._threat_notices.monster.site
				assert(s.revealed.has(site) and s.monsters.any(func(m):return site==Vector2i(Vector2(m.pos).round())))
				snapshots.append([s.elapsed_ticks,n,site]);previous=n
			if n>=2:break
		print("M14_FIRST_LIVE_SITES ",snapshots)
		print("M14_REVEAL_CONTACTS ",s.elapsed_ticks," sites=",g._threat_notices," pending=",g._threat_notice_pending.size()," actors=",s.monsters.map(func(m):return [m.cell,m.pos,m.state])," events=",events)
		assert(g._threat_notices.has("monster") and g._threat_notices.monster.count==2 and s.revealed.has(g._threat_notices.monster.site) and g.hud._rescue_notice_badge.visible)
		print("M14_TWO_HIDDEN_REAL_CONTACTS_OK");quit();return
	assert(not lava and actor.state=="roaming" and not s.revealed.has(actor.den) and g._threat_notices.is_empty() and not g.hud._rescue_notice_badge.visible and events.is_empty())
	if "legacy" in a:assert(g.hud._status.text=="Вылазка продолжена." and g._threat_notice_pending.is_empty())
	print("HIDDEN_COLD_BEFORE ",a," pending=",g._threat_notice_pending.size()," HUD=",g.hud._status.text)
	await click_map(GATE)
	clock_until("actual newly surveyed live first contact",func():return s.revealed.has(actor.cell),35.)
	print("HIDDEN_COLD_AFTER ",a," actor=",actor.cell," sightings=",g._threat_notices," events=",events)
	assert(g._threat_notices.has("monster")==not baseline and events.is_empty())
	if not baseline:
		assert(g._threat_notices.monster.count==1 and g._threat_notices.monster.site==Vector2i(Vector2(actor.pos).round()) and g.hud._rescue_notice_badge.visible)
		var before:=[s.elapsed_ticks,s.revealed.duplicate(),s.workers.duplicate(true),actor.duplicate(true)]
		input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
		assert(g.hud._rescue_notice_detail.text.contains("Ледяной монстр"))
		input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
		assert(not g._threat_notices.has("monster") and before==[s.elapsed_ticks,s.revealed,s.workers,actor])
		key(KEY_F5);assert(not Save.read_slot().has("pending_contacts"))
	print("FIRST_LIVE_CONTACT_COLD_OK ",a);quit()

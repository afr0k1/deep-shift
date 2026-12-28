extends "res://tests/m17_separate_freight_frontend_test.gd"

const PRESSURE:=[Vector2i(8,2),Vector2i(10,2),Vector2i(3,4),Vector2i(5,4)]
func switch_alarm(on:bool):
	assert(g.sim.defense_alert_active!=on);var b:Button=g.hud._defense_button;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.);assert(g.sim.defense_alert_active==on)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m17" and s.resource_priority.get("lava_truck_fleet")==true and not s.finished and s.active_worker_count()==7)
	var old:bool="old" in a;key(KEY_F4);var note:String=g.pause_menu._brief_text.text;assert(note.contains("пустых самосвалов") and note.contains("лавовым монстром на сухом подходе")==not old);key(KEY_F4)
	var hits:Array=[];var bites:Array=[];var switches:Array=[]
	s.defense_pusher_contact.connect(func(i,k,d):hits.append([g.sim.elapsed_ticks,i,k,d]))
	s.creature_audio_event.connect(func(c,p):if c=="monster_crunch":bites.append([g.sim.elapsed_ticks,p]))
	s.defense_alarm_changed.connect(func(on):switches.append(on))
	if "layouts" in a:
		assert(not old and s.crystals==6 and s.pusher_available())
		var ix:=-1
		for i in s.workers.size():
			key(KEY_1);g.world.focus_cell(s.workers[i].cell,8.,-.7);g.world.render(s,0.)
			if click_worker_pixel(i):ix=i;break
		assert(ix>=0);var start:=[s.workers.duplicate(true),s.crystals,s.monsters.duplicate(true),s.elapsed_ticks]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var boxes:Array=[]
				for b:Button in [g.hud._miner_buttons.pusher[0],g.hud._belt_action,g.hud._defense_button]:
					var r:=b.get_global_rect();assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(r) and boxes.all(func(o):return not o.intersects(r)),str([size,scale_type,b.name,r]));boxes.append(r)
				assert(not g.hud._miner_buttons.freezer[0].is_visible_in_tree())
		assert(start==[s.workers,s.crystals,s.monsters,s.elapsed_ticks]);print("M17_GUARD_AND_ALARM_18_LAYOUTS");quit();return
	if "arm" in a:
		assert(s.crystals==6 and s.monsters.is_empty() and not s.auto_collect)
		if old:assert(not s.defense_alert_enabled and not s.pusher_available() and not g.hud._defense_button.visible)
		else:
			assert(s.pusher_available() and not s.freezer_available() and not s.defense_alert_active and g.hud._defense_button.visible)
			var guard:=-1
			for i in s.workers.size():
				key(KEY_F1);key(KEY_1);g.world.focus_cell(s.workers[i].cell,8.,-.7);g.world.render(s,0.)
				if click_worker_pixel(i):guard=i;break
			assert(guard>=0);var tool:Button=g.hud._miner_buttons.pusher[0];assert(tool.is_visible_in_tree() and not tool.disabled)
			input_click(tool.get_global_rect().get_center());await process_frame
			assert(s.workers[guard].state=="fetching_tool" and s.workers[guard].tool_pending=="pusher" and not s.workers[guard].tools.has("pusher"));key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[guard]==s.workers[guard])
			print("M17_GUARD_GOES_TO_REAL_STORE worker=",guard," from=",s.workers[guard].cell," target=",s.workers[guard].target," t=",s.elapsed_ticks);quit();return
	if "wave" in a or ("arm" in a and old):
		if not old:
			var guard:int=s.workers.find_custom(func(w):return w.state=="fetching_tool" and w.tool_pending=="pusher");assert(guard>=0)
			clock_until("worker physically obtains existing Pusher at tool store",func():return s.workers[guard].tools.has("pusher"),25.)
			assert(s.workers[guard].cell==s.base and s.workers[guard].state=="idle");await switch_alarm(true);assert(s._guard_on_duty(s.workers[guard]))
		await auto(true)
		for p in PRESSURE:await point_lake(p,KEY_1)
		clock_until("four ordinary deposits raise stock to ten and start natural first lava approach",func():return s.stock_lava_ambushes[0].triggered,80.)
		assert(hits.is_empty() and s.crystals==10 and s.delivered_crystals==11 and s.monsters.size()==1 and s.monsters[0].state=="warning" and not s.stock_lava_ambushes[1].triggered and s.cells[PASSAGE]=="wall")
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters)
		print("M17_TEN_WARNING_F5 old=",old," equipped=",s.workers.filter(func(w):return w.tools.has("pusher")).size()," alert=",s.defense_alert_active," t=",s.elapsed_ticks);quit();return
	if "bare" in a:
		if not old:await switch_alarm(false)
		clock_until("unprotected early raid takes one real crystal at the nearest powered building",func():return not bites.is_empty(),30.)
		assert(s.crystals==9 and s.delivered_crystals==11 and hits.is_empty() and s.monsters_repelled==0 and s.monsters[0].state=="retreating")
		print("M17_UNPROTECTED_DEPOT_RAID old=",old," bite=",bites[0]," t=",s.elapsed_ticks);quit();return
	var guard:int=s.workers.find_custom(func(w):return w.tools.has("pusher"));assert(guard>=0)
	if "contact" in a:
		assert(s.defense_alert_active and s.workers[guard].cell==s.base and s._guard_on_duty(s.workers[guard]))
		clock_until("first lava approach reaches dry shore and only then meets the actual posted worker",func():return not hits.is_empty(),35.)
		assert(hits.size()==1 and hits[0][1]==guard and hits[0][2]==0 and hits[0][3]==.5 and bites.is_empty() and s.crystals==10 and s.monsters_repelled==0 and not s.monsters[0].repelled and s.monsters[0].has("pusher_recovery"))
		var mon:Dictionary=s.monsters[0];assert(s.cells[mon.cell] in ["floor","base","rubble"] and s.cells[mon.next] in ["floor","rubble","base"])
		var keep:=mon.duplicate(true);key(KEY_SPACE)
		for n in 40:g._process(1./30.)
		assert(mon==keep);key(KEY_SPACE);await switch_alarm(false);key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters[0]==keep)
		for fault in ["missing","ice","hot","long"]:
			var edit:=slot.duplicate(true)
			match fault:
				"missing":edit.state.resource_priority.erase("lava_field_pusher")
				"ice":edit.state.monsters[0].kind="ice"
				"hot":edit.state.cells[mon.cell]="lava"
				"long":edit.state.monsters[0].pusher_recovery=9.
			assert(Save._prepare(edit).is_empty(),fault)
		print("M17_FIRST_LAVA_DRY_FIELD_CONTACT edge=",mon.cell," -> ",mon.next," guard=",guard," t=",s.elapsed_ticks);quit();return
	assert("win" in a and not s.defense_alert_active and s.monsters[0].has("pusher_recovery"))
	clock_until("real cooldown expires after restarting, without replay or free credit",func():return not s.monsters[0].has("pusher_recovery"),5.)
	assert(s.monsters[0].has("defense_cooldown") and hits.is_empty() and bites.is_empty() and s.crystals==10)
	clock_until("unfenced monster can still finish its delayed approach",func():return not bites.is_empty(),30.)
	assert(s.crystals==9 and s.delivered_crystals==11 and s.monsters_repelled==0 and hits.is_empty());print("M17_DELAYED_RAID_AFTER_RELEASE ",bites[0])
	await point_lake(PASSAGE,KEY_1);clock_until("open eastern cavern for actual remaining mining",func():return s.cells[PASSAGE] in ["floor","rubble"],55.)
	for wave in 100:
		if s.finished or s.failed:break
		var choices:Array=[]
		for p in s.revealed:
			if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:choices.append(p)
		choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for p in choices.slice(0,maxi(0,10-s.queued.size())):await point_lake(p,KEY_1)
		for j in 160:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals>=30 and s.stock_lava_ambushes.all(func(w):return w.triggered) and s.workers[guard].tools.has("pusher") and s.monsters_repelled==0)
	print("M17_MANUAL_ALARM_COLD_REAL_VICTORY stock=",s.crystals," counted=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()

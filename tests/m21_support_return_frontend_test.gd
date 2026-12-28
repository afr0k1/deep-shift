extends "res://tests/m21_second_support_recruit_frontend_test.gd"
const PLANT:=Vector2i(1,7)
func tile(c:Vector2i,code:Key):
	key(code)
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(c,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(c)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);return
	assert(false,str([c,g.sim.revealed.has(c),g.sim.cells.get(c),g.mode]))
func inspect_at(c:Vector2i):
	tile(c,KEY_1);await process_frame;g._process(0.);assert(g._selected_structure==c)
func confirm(b:Button):
	var d:Window=g._evacuation_dialog;input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m21")
	if "fresh" in a:
		await clear_base();await up_to_ten();await build_second();assert(s.reinforcement_capacity()==20)
		var port:Vector2i=await request_one();assert(s.pending_reinforcement.cell==port)
		clock_until("eleventh actually arrives with two support stations",func():return s.active_worker_count()==11,6.)
		assert(s.structures[SECOND].powered and s.structures[AIR].powered)
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==11)
	if "old" in a:
		assert(not s.resource_priority.has("paid_air_salvage") and s.building_return_value(SECOND)==Vector2i.ZERO)
		await inspect_at(SECOND);assert(not g.hud._return_action.is_visible_in_tree() and s.structures[SECOND].powered and s.reinforcement_capacity()==20)
		print("M21_PREVIOUS_PAID_SUPPORT_NOT_RETURNABLE count=",s.active_worker_count()," stock=",s.crystals," air=",s.oxygen_remaining);quit();return
	if "early" in a or "fresh" in a:
		assert(s.active_worker_count()==11 and s.building_return_value(SECOND)==Vector2i(2,1) and s.building_return_value(AIR)==Vector2i.ZERO and s.building_return_value(PLANT)==Vector2i.ZERO)
		await inspect_at(AIR);assert(not g.hud._return_action.is_visible_in_tree())
		await inspect_at(SECOND);assert(g.hud._return_action.is_visible_in_tree())
		var slot:=Save.read_slot()
		for issue in ["invented","double","wrong_price","wrong_building","missing"]:
			var edit:=slot.duplicate(true);var q:Dictionary=edit.state
			match issue:
				"invented":q.structures[AIR].building_paid=Vector2i(2,1)
				"double":q.structures[SECOND].building_paid=Vector2i(4,2)
				"wrong_price":q.structures[SECOND].building_paid=Vector2i(15,3)
				"wrong_building":q.structures[PLANT].building_paid=Vector2i(2,1)
				"missing":q.resource_priority.erase("paid_air_salvage")
			assert(Save._prepare(edit).is_empty(),issue)
		print("M21_GENUINE_SECOND_AIR_RECEIPT prior=0 second=",s.building_return_value(SECOND)," crew=",s.active_worker_count());quit();return
	if "hold" in a:
		assert(s.crystals==5 and s.active_worker_count()==11 and s.auto_collect)
		for c in [Vector2i(10,6),Vector2i(21,3)]:
			tile(c,KEY_1)
			clock_until("natural gallery opening "+str(c),func():return s.cells[c] in ["floor","rubble"],90.)
		for batch in 25:
			if s.crystals==39:break
			assert(s.crystals<39 and not s.finished)
			var options:Array=[]
			for c:Vector2i in s.revealed:
				if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:options.append(c)
			options.sort_custom(func(a,b):return a.distance_squared_to(s.base)<b.distance_squared_to(s.base))
			var amount:=mini(mini(39-s.crystals,7),options.size());assert(amount>0,str([batch,s.crystals,options]))
			for c:Vector2i in options.slice(0,amount):tile(c,KEY_1)
			clock_until("batch "+str(batch)+" fully carried",func():return s.queued.is_empty() and s.workers.all(func(w):return w.state=="idle") and s.piles.values().all(func(p):return p.crystal==0),240.)
			print("M21_EXACT_BATCH ",batch," stored=",s.crystals)
		assert(s.crystals==39 and not s.finished and s.structures[SECOND].powered and s.structures[AIR].powered and s.active_worker_count()==11 and s.building_return_value(SECOND)==Vector2i(2,1))
		input_click(g.hud._auto_button.get_global_rect().get_center());assert(not s.auto_collect)
		await inspect_at(SECOND);assert(g.hud._return_action.is_visible_in_tree() and not g.hud._return_action.disabled,s.building_return_error(SECOND))
		key(KEY_F5);assert(Save.read_slot().state.crystals==39 and Save.read_slot().state.structures[SECOND].building_paid==Vector2i(2,1))
		print("M21_39_STOCK_TWO_AIR_F5 crew=",s.active_worker_count()," air=",s.oxygen_remaining," ore=",s.ore," deliveries=",s.delivered_crystals);quit();return
	if "remove" in a:
		assert(s.crystals==39 and not s.auto_collect and s.active_worker_count()==11 and s.structures[AIR].powered and s.structures[SECOND].powered)
		await inspect_at(SECOND);var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled)
		var before:=[s.ore,s.crystals,s.delivered_crystals,s.oxygen_remaining,s.elapsed_ticks]
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("2 руды и 1") and g._evacuation_dialog.dialog_text.contains("сейчас: 11") and g._evacuation_dialog.get_cancel_button().has_focus())
		for j in 15:g._process(1./30.)
		await confirm(g._evacuation_dialog.get_cancel_button());assert(s.structures[SECOND].powered and s.reinforcement_capacity()==20 and not s.piles.has(SECOND))
		input_click(b.get_global_rect().get_center());await process_frame;await confirm(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(SECOND) and s.piles[SECOND]=={"ore":2,"crystal":1,"return_crystal":1} and s.structures[AIR].powered and s.reinforcement_capacity()==10 and is_equal_approx(s.oxygen_rate(),-1./7.))
		assert(before==[s.ore,s.crystals,s.delivered_crystals,s.oxygen_remaining,s.elapsed_ticks] and not s.finished)
		var start:int=s.elapsed_ticks;clock_until("one second of real oxygen loss for eleven",func():return s.elapsed_ticks-start>=30,3.)
		assert(is_equal_approx(before[3]-s.oxygen_remaining,1./7.) and s.crystals==39)
		key(KEY_F5);assert(Save.read_slot().state.piles[SECOND].return_crystal==1)
		print("M21_PAID_LIFE_SUPPORT_COLD_GROUND cap20->10 rate=",s.oxygen_rate()," air=",s.oxygen_remaining," bank=39");quit();return
	if "receipt" in a:
		assert(s.crystals==39 and s.piles[SECOND]=={"ore":2,"crystal":1,"return_crystal":1} and not s.structures.has(SECOND))
		var mining:int=s.delivered_crystals;var evidence:Array=[]
		s.resource_handled.connect(func(c,p):if c in ["pickup_crystal","store_crystal_seat","deposit_crystal"]:evidence.append([c,p]))
		choose(0);var p:=Vector2.INF
		for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
			g.world.focus_cell(SECOND,7.,yaw);g.world.render(s,0.)
			for x in [-.4,-.23,0.,.23,.4]:
				for y in [-.4,-.23,0.,.23,.4]:
					var at:Vector2=g.world.cam.unproject_position(Vector3(SECOND.x+x,.04,SECOND.y+y))
					if not g.world._is_crew_pointer_blocked(at) and g.world._pick(at)==SECOND:p=at;break
				if p.is_finite():break
			if p.is_finite():break
		assert(p.is_finite())
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.shift_pressed=true;e.pressed=down;root.push_input(e,true)
		var w:Dictionary=s.workers[0];assert(w.pile_kind=="crystal" and w.get("personal_pickup",false))
		clock_until("picked-up refund not yet a win",func():return w.cargo=="crystal" and w.get("refund_crystals",0)==1,45.)
		assert(not s.finished and s.crystals==39 and s.delivered_crystals==mining and evidence==[["pickup_crystal",SECOND]])
		key(KEY_F5);assert(Save.read_slot().state.workers[0].refund_crystals==1)
		print("M21_AIR_REFUND_IN_HAND_STILL_39 worker=",0," position=",w.pos," air=",s.oxygen_remaining);quit();return
	if "win" in a:
		var w:Dictionary=s.workers[0];assert(s.crystals==39 and w.cargo=="crystal" and w.refund_crystals==1 and not s.finished and s.active_worker_count()==11)
		var mining:int=s.delivered_crystals;var evidence:Array=[]
		s.resource_handled.connect(func(c,p):if c in ["pickup_crystal","store_crystal_seat","deposit_crystal"]:evidence.append([c,p]))
		clock_until("actual receipt at Tool Store completes M21",func():return s.finished,45.)
		assert(s.crystals==40 and s.delivered_crystals==mining and evidence.size()==1 and evidence[0][1]==s.base and s.piles[SECOND]=={"ore":2,"crystal":0} and s.active_worker_count()==11 and not s.failed)
		print("M21_SUPPORT_RECOVERY_REAL_WIN 39->40 no new mining; event=",evidence," mined=",mining," air=",s.oxygen_remaining," tick=",s.elapsed_ticks);quit();return

extends "res://tests/named_veteran_recall_frontend_test.gd"
const STATION:=Vector2i(1,3)
const AIR:=Vector2i(1,2)

func start_m04():
	assert(g.completed.has("m03") and not g.completed.has("m04"))
	await launch_row(3);g.set_process(false);g._process(0.)
	assert(g.current_id=="m04" and not g.sim.shield_enabled and g.sim.active_worker_count()==2 and is_equal_approx(g.sim.oxygen_rate(),-1.0))

func open_departure(i:int):
	# A regular selected-unit command, followed by the actual existing
	# selected-card button and native confirmation dialog.
	assert(select_worker(i));g._process(0.)
	var button:Button=g.hud._miner_evacuation
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame
	assert(g._evacuation_dialog.visible and g._evacuation_index==i and g.world.animation_paused)

func dialog_decision(confirm:bool):
	var d:Window=g._evacuation_dialog
	# Actual confirmation-modal keyboard route. Cancel always gets focus on
	# open; Tab moves to confirmation, and Enter activates the focused choice.
	if confirm:d.get_ok_button().grab_focus()
	else:d.get_cancel_button().grab_focus()
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER;e.pressed=down;d.push_input(e,true)
	await process_frame;await process_frame

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "legacy" in args:
		await start_m04()
		assert(select_worker(0));g._process(0.)
		assert(not g.hud._miner_evacuation.is_visible_in_tree() and not g.sim.can_evacuate_worker(0))
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("voluntary_evacuation"))
		print("M04_VOLUNTARY_OLD_BASELINE_OK no selected departure on prior air mission")
		quit();return
	if "legacy-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and not g.sim.shield_enabled and not g.sim.can_evacuate_worker(0))
		assert(select_worker(0));g._process(0.);assert(not g.hud._miner_evacuation.visible)
		print("M04_VOLUNTARY_LEGACY_CONTINUE_OK no feature injected into prior save")
		quit();return
	if "prepare-name" in args:
		# This profile genuinely completed M01 and M02 in the real earlier
		# player-input route; no campaign prerequisites are manually set.
		assert(g.completed.has("m01") and g.completed.has("m02") and not g.completed.has("m03"))
		await launch_row(2);g.set_process(false);g._process(0.)
		assert(g.current_id=="m03")
		await upgrade(0)
		clock_until("actual belt qualification for named veteran",func():return g.sim.workers[0].belt_level==1,20.)
		await rename_actual(0,NAME)
		# Naming focuses a close camera on the worker. Save there; a genuine
		# cold Continue starts in the ordinary campaign framing.
		key(KEY_F5)
		var saved:=Save.read_slot()
		assert(saved.worker_names[0]==NAME and saved.service.name_edits[0].text==NAME)
		print("M04_VOLUNTARY_M03_TRAINING_SAVED real belt and name")
		quit();return
	if "graduate" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g._worker_names.get(0)==NAME and g.sim.workers[0].belt_level==1)
		for c in [Vector2i(3,7),Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:cell(c,KEY_1)
		clock_until("actual M03 victory with named worker",func():return g.sim.finished and g.completed.has("m03"),180.)
		assert(g.sim.crystals==5 and g.crew_service.roster[ID]==1<<Crew.BELT_SHIFT and g.crew_service.name_of(ID)==NAME)
		print("M04_VOLUNTARY_NAMED_M03_GRADUATE_OK genuine campaign profile")
		quit();return
	if "write" in args:
		await start_m04()
		assert(g.sim.voluntary_evacuation_enabled() and g.crew_service.name_of(ID)==NAME)
		var count:int=g.sim.workers.size()
		cell(g.sim.base,KEY_1);await process_frame
		var b:Button=g.hud._main_recruit_button
		assert(b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center())
		clock_until("actual named veteran recruitment",func():return g.sim.active_worker_count()==3,10.)
		assert(g.crew_service.assigned[count]==ID and g._worker_names[count]==NAME and g.sim.workers[count].belt_level==1)
		assert(is_equal_approx(g.sim.oxygen_rate(),-1.5))
		await rename_actual(count,SECOND)
		await open_departure(count)
		var tick:int=g.sim.elapsed_ticks;var oxygen:float=g.sim.oxygen_remaining
		for i in 12:g._process(.05)
		assert(tick==g.sim.elapsed_ticks and oxygen==g.sim.oxygen_remaining and g.sim.active_worker_count()==3)
		await dialog_decision(false)
		assert(not g._evacuation_dialog.visible and g.sim.active_worker_count()==3 and g._worker_names[count]==SECOND)
		await open_departure(count);await dialog_decision(true)
		assert(not g._evacuation_dialog.visible and g.sim.active_worker_count()==2 and g.sim.workers.size()==3 and g.sim.workers[count].state=="evacuated")
		assert(not g.sim.workers[count].has("shield") and g.sim.workers[count].belt_level==1 and g.crew_service.safe[count] and g._worker_names[count]==SECOND)
		assert(is_equal_approx(g.sim.oxygen_rate(),-1.0) and not g.sim.shield_enabled and g.hud._operations.text.contains("/2"))
		assert(not g.world.miners[count].visible)
		var site:Vector2i=g.sim.workers[count].cell
		assert(g.sim._reinforcement_bay(g.sim.base)==site and not g.sim.workers.any(func(w):return w.state!="evacuated" and w.cell==site))
		key(KEY_F5)
		var slot:=Save.read_slot()
		assert(slot.state.resource_priority.voluntary_evacuation and slot.state.workers[count].state=="evacuated" and not slot.state.workers[count].has("shield"))
		assert(slot.worker_names[count]==SECOND and slot.service.safe[count])
		for invalid in ["flag","wrong_type","shield","all"]:
			var bad:=slot.duplicate(true)
			match invalid:
				"flag":bad.state.resource_priority.erase("voluntary_evacuation")
				"wrong_type":bad.state.resource_priority.voluntary_evacuation=1
				"shield":bad.state.workers[count]["shield"]=0
				"all":
					for w in bad.state.workers:w.state="evacuated";w.target=Vector2i(-1,-1);w.path=[];w.cargo="";w.cargo_units=[]
			assert(Save._prepare(bad).is_empty(),invalid)
		print("M04_VOLUNTARY_DEPARTURE_SAVE_OK actual named veteran, no shield damage, active 3→2, rate -1.5→-1, modal cancellation and safe saved")
		quit();return
	if "refill-bay" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false);g._process(0.)
		var old:int=g.crew_service.assigned.keys()[0]
		var site:Vector2i=g.sim.workers[old].cell
		var before:int=g.sim.workers.size()
		assert(g.sim.active_worker_count()==2 and g.sim.workers[old].state=="evacuated")
		assert(g.sim._reinforcement_bay(g.sim.base)==site)
		var b:Button=g.hud._main_recruit_button
		assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center())
		clock_until("replace crew through evacuated bay",func():return g.sim.active_worker_count()==3,10.)
		assert(g.sim.workers[before].cell==site and g.sim.workers[before].state=="idle")
		assert(not g.world.miners[old].visible and g.world.miners[before].visible)
		assert(g.crew_service.assigned.get(before,"")!=ID and g.crew_service.safe[old])
		key(KEY_F5)
		var data:=Save.read_slot()
		assert(data.state.workers[old].state=="evacuated" and data.state.workers[before].cell==site)
		print("M04_VOLUNTARY_REFILL_BAY_OK evacuated bay reused at ",site,"; old hidden and identity not cloned")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m04" and g.sim.active_worker_count()==2 and g.sim.voluntary_evacuation_enabled() and not g.sim.shield_enabled)
		var index:int=g.crew_service.assigned.keys()[0]
		assert(g.crew_service.safe[index] and g._worker_names[index]==SECOND and g.sim.workers[index].state=="evacuated" and not g.sim.workers[index].has("shield"))
		assert(is_equal_approx(g.sim.oxygen_rate(),-1.0) and not g.world.miners[index].visible)
		# Real moving worker is occupied; he may not leave while in transit.
		g.world.miner_pressed.emit(0);g.world.ground_command.emit(Vector2i(4,4));g._process(0.)
		assert(g.sim.workers[0].state=="direct_move" and not g.sim.can_evacuate_worker(0))
		assert(g.hud._miner_evacuation.visible and g.hud._miner_evacuation.disabled)
		clock_until("actual movement completes",func():return g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==Vector2i(4,4),20.)
		await open_departure(0);await dialog_decision(true)
		assert(g.sim.active_worker_count()==1 and is_equal_approx(g.sim.oxygen_rate(),-.5) and g.sim.workers[0].state=="evacuated")
		assert(select_worker(1));g._process(0.)
		assert(g.hud._miner_evacuation.visible and g.hud._miner_evacuation.disabled and not g.sim.can_evacuate_worker(1))
		g.hud.miner_evacuation_requested.emit();assert(not g._evacuation_dialog.visible and g.sim.active_worker_count()==1)
		cell(STATION,KEY_3)
		clock_until("real generator with one active worker",func():return g.sim.structures.get(STATION,{}).get("powered",false),90.)
		cell(AIR,KEY_5)
		clock_until("actual support victory with one active worker",func():return g.sim.finished,120.)
		assert(g.sim.active_worker_count()==1 and g.sim.oxygen_remaining>0. and g.crew_service.name_of(ID)==SECOND and g.crew_service.roster[ID]==1<<Crew.BELT_SHIFT)
		print("M04_VOLUNTARY_COLD_VICTORY_OK 2→1 active, -1→-.5 oxygen, last and busy denied; name committed, air ",g.sim.oxygen_remaining)
		quit();return
	if "recall" in args:
		assert(g.completed.has("m04") and g.crew_service.name_of(ID)==SECOND)
		await launch_row(5);g.set_process(false);g._process(0.)
		assert(g.current_id=="m06")
		var n:int=g.sim.workers.size()
		var b:Button=g.hud._main_recruit_button;assert(b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center())
		clock_until("same named veteran recalled after voluntary departure",func():return g.sim.workers.size()==n+1,10.)
		assert(g.crew_service.assigned[n]==ID and g._worker_names[n]==SECOND and g.sim.workers[n].belt_level==1)
		print("M04_VOLUNTARY_REAL_RECALL_OK M06 same identity, qualification and revised name")
		quit();return
	assert(false,"required mode")

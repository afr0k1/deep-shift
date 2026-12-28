extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
const FINAL_GATE:=Vector2i(17,14)
const FORWARD:=Vector2i(16,14)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m09" and s.workers==old.state.workers and s.elapsed_ticks==old.state.elapsed_ticks)
	if "all" in a:
		assert(s.resource_priority.get("transport_guard_post",false))
		if "prepare" in a:
			clock_until("first carried mineral cleared before personal tool request",func():return s.workers.all(func(k):return k.state=="idle" and k.stun<=0.),45.)
			for j in [1,2]:
				await choose(j)
				var button:Button=g.hud._miner_buttons["pusher"][0]
				assert(button.is_visible_in_tree() and not button.disabled)
				input_click(button.get_global_rect().get_center());await process_frame
				clock_until("worker "+str(j)+" physically issued guard tool",func():return s.workers[j].state=="idle" and s.workers[j].tools.has("pusher"),25.)
			assert(not s.defense_alert_active and s.workers.all(func(k):return k.tools.has("pusher")))
			key(KEY_1);await click_map(FINAL_GATE)
			clock_until("real drilling began before the alarm",func():return driller_at(FINAL_GATE)>=0,45.)
			await alert(true)
			clock_until("already committed drilling opens the final passage",func():return s.revealed.has(s.recover_cell) and s.transport_guard_wait(),35.)
			var where:Array=s.workers.map(func(k):return k.cell);var t:int=s.elapsed_ticks
			steps(60)
			assert(s.elapsed_ticks>t and not s.recovered_vehicle and not s.finished and where==s.workers.map(func(k):return k.cell) and s.transport_guard_wait())
			assert(g.hud._objective.text.begins_with("Все на посту") and s.message==g.hud._objective.text)
			key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers and slot.state.defense_alert_active)
			var invalid:=slot.duplicate(true);invalid.state.resource_priority.transport_guard_post=false;assert(Save._prepare(invalid).is_empty())
			print("M09_ALL_GUARDS_F5_OK t=",s.elapsed_ticks," positions=",where," hint=",g.hud._objective.text);quit();return
		assert(s.transport_guard_wait() and not s.recovered_vehicle and not s.finished)
		var where:Array=s.workers.map(func(k):return k.cell)
		if "layout" in a:
			var before:=[s.workers.duplicate(true),s.revealed.duplicate(),s.elapsed_ticks,s.oxygen_remaining]
			for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
				root.size=size;await process_frame
				for density in ["compact","auto","large"]:
					g.hud.set_ui_scale(density);g._process(0.);await process_frame
					var label:Label=g.hud._objective
					assert(label.text.begins_with("Все на посту") and label.get_line_count() in [1,2] and label.get_line_count()==label.get_visible_line_count(),str([size,density,label.get_line_count(),label.get_visible_line_count()]))
					assert(root.get_visible_rect().encloses(label.get_global_rect()) and not label.get_global_rect().intersects(g.hud._progress.get_global_rect()))
			assert(before==[s.workers,s.revealed,s.elapsed_ticks,s.oxygen_remaining])
			print("M09_ALL_GUARDS_18_LAYOUT_OK");quit();return
		var chosen:int
		if "manual" in a:
			chosen=2;await route_to(chosen,s.recover_cell)
			assert(s.defense_alert_active and g.hud._objective.text=="Шахтёр идёт к транспорту." and not s.recovered_vehicle)
		else:
			await alert(false)
			clock_until("automatic escort released by cancelling alarm",func():return s.workers.any(func(k):return k.state=="recovering"),3.)
			chosen=s.workers.find_custom(func(k):return k.state=="recovering")
		clock_until("actual chosen worker reaches transport",func():return s.recovered_vehicle,60.)
		assert(s.finished and not s.failed and s.workers[chosen].cell==s.recover_cell and s.defense_alert_active==("manual" in a))
		if "manual" in a:
			for n in [0,1]:assert(s.workers[n].cell==where[n] and s._guard_on_duty(s.workers[n]))
		print("M09_ALL_GUARDS_WIN_OK ",a," chosen=",chosen," air=",s.oxygen_remaining," tick=",s.elapsed_ticks);quit();return
	if "finish" in a:
		var j:int=s.workers.find_custom(func(k):return k.state=="recovering")
		assert(j==(0 if "baseline" in a else 1) and s.defense_alert_active and not s.recovered_vehicle)
		clock_until("first physical Tunnel Transport arrival",func():return s.recovered_vehicle,60.)
		assert(s.finished and not s.failed and s.workers[j].cell==s.recover_cell)
		if j!=0:assert(s.workers[0].cell==FORWARD and s.workers[0].state=="idle" and s._guard_on_duty(s.workers[0]))
		print("M09_GUARD_TRANSPORT_COLD_WIN j=",j," t=",s.elapsed_ticks," oxygen=",s.oxygen_remaining);quit();return
	assert(s.workers[0].tools.has("pusher") and s.revealed.has(FINAL_GATE) and s.cells[FINAL_GATE]=="wall" and not s.recovered_vehicle)
	await alert(true)
	await route_to(0,FORWARD)
	clock_until("equipped guard at real forward post",func():return s.workers[0].state=="idle" and s.workers[0].cell==FORWARD,35.)
	key(KEY_1);await click_map(FINAL_GATE)
	clock_until("application orders worker to actual transport",func():return s.workers.any(func(k):return k.state=="recovering"),65.)
	var j:int=s.workers.find_custom(func(k):return k.state=="recovering")
	print("M09_GUARD_RECOVERY_OBS j=",j," t=",s.elapsed_ticks," all=",s.workers.map(func(k):return [k.cell,k.state,k.stun,k.path.size()])," guard=",s._guard_on_duty(s.workers[0])," target=",s.recover_cell)
	assert(j==(0 if "baseline" in a else 1) and s.defense_alert_active and not s.recovered_vehicle)
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M09_GUARD_TRANSPORT_PENDING_F5");quit()

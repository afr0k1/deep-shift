extends "res://tests/m04_voluntary_evacuation_frontend_test.gd"
const M21_NAME:="Север"
const M21_ID:="m21:0"

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "legacy" in args or "write" in args:
		assert(Campaign.entry("m21",g.completed).unlocked)
		await launch_row(20);g.set_process(false);g._process(0.)
		assert(g.current_id=="m21" and g.sim.oxygen_economy and g.sim.active_worker_count()==7)
		assert(not g.sim.shield_enabled and g.sim.reinforcements_enabled==g.sim.resource_priority.get("air_raiders_port",false) and g.sim.pending_reinforcement.is_empty() and is_equal_approx(g.sim.oxygen_rate(),-1.))
		if "legacy" in args:
			assert(select_worker(0));g._process(0.)
			assert(not g.hud._miner_evacuation.visible and not g.sim.can_evacuate_worker(0))
			key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("voluntary_evacuation"))
			print("M21_VOLUNTARY_OLD_SAVED seven miners; old M21 has no manual return")
			quit();return
		await upgrade(0)
		clock_until("actual M21 belt graduation",func():return g.sim.workers[0].belt_level==1,20.)
		await rename_actual(0,M21_NAME)
		await open_departure(0);var ticks:int=g.sim.elapsed_ticks;var oxygen:float=g.sim.oxygen_remaining
		for i in 12:g._process(.05)
		assert(ticks==g.sim.elapsed_ticks and g.sim.oxygen_remaining==oxygen)
		await dialog_decision(false)
		assert(g.sim.active_worker_count()==7 and is_equal_approx(g.sim.oxygen_rate(),-1.))
		await open_departure(0);await dialog_decision(true)
		assert(g.sim.active_worker_count()==6 and is_equal_approx(g.sim.oxygen_rate(),-6./7.))
		assert(not g.world.miners[0].visible and g.sim.workers[0].state=="evacuated" and not g.sim.workers[0].has("shield"))
		assert(g.crew_service.safe.get(0)==true and g._worker_names.get(0)==M21_NAME)
		assert(g.hud._operations.text.contains("/6"))
		key(KEY_F5)
		var data:=Save.read_slot()
		assert(data.state.resource_priority.voluntary_evacuation and data.state.workers[0].state=="evacuated" and data.worker_names[0]==M21_NAME)
		var missing:=data.duplicate(true);missing.state.resource_priority.erase("voluntary_evacuation")
		assert(Save._prepare(missing).is_empty())
		print("M21_VOLUNTARY_SAVED actual named graduate safe, 7→6, -1→-6/7, no shield damage or recruitment")
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m21")
	if "pilot" in args:
		var i:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout" and w.get("pilot",false))
		assert(i>=0 and g.sim.voluntary_evacuation_enabled())
		var crew:int=g.sim.active_worker_count()
		var before:Array=[g.sim.workers[i].duplicate(true),g.sim.ore,g.sim.crystals]
		assert(not g.sim.can_evacuate_worker(i) and not g.sim.request_evacuate_worker(i))
		assert(g.sim.active_worker_count()==crew and before==[g.sim.workers[i],g.sim.ore,g.sim.crystals])
		print("M21_VOLUNTARY_AIRBORNE_DENIED real trained pilot at ",g.sim.workers[i].cell,"; no abandonment or refund")
		quit();return
	if "legacy-read" in args:
		assert(g.sim.active_worker_count()==7 and not g.sim.voluntary_evacuation_enabled())
		assert(select_worker(0));g._process(0.)
		assert(not g.hud._miner_evacuation.visible and not g.sim.can_evacuate_worker(0))
		print("M21_VOLUNTARY_LEGACY_CONTINUE_OK old unmodified air and no injected departure")
		quit();return
	assert("cold" in args and g.sim.workers[0].state=="evacuated" and g.crew_service.safe[0] and g._worker_names[0]==M21_NAME)
	assert(is_equal_approx(g.sim.oxygen_rate(),-6./7.) and not g.world.miners[0].visible)
	var fresh:float=g.sim.oxygen_remaining
	var start:int=g.sim.elapsed_ticks
	clock_until("three actual seconds of six-person air loss",func():return g.sim.elapsed_ticks-start>=90,10.)
	assert(is_equal_approx(fresh-g.sim.oxygen_remaining,18./7.))
	print("M21_VOLUNTARY_COLD_AIR_OK three seconds use 18/7 actual reserve")
	quit()

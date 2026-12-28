extends "res://tests/campaign_field_belt_frontend_test.gd"
const PLANT:=Vector2i(2,13)
const AIR:=Vector2i(2,12)

func power_click():
	cell(AIR,KEY_1);await process_frame
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "prepare" in args or "old" in args or "loss" in args or "old-loss" in args:
		assert(Campaign.entry("m09",g.completed).unlocked)
		await launch_row(8);g.set_process(false);g._process(0.)
		assert(g.current_id=="m09" and g.sim.workers.size()==3 and g.sim.oxygen_capacity==( -1. if "old" in args or "old-loss" in args else 100.))
		assert(is_equal_approx(g.sim.oxygen_rate(),-1.))
		if "loss" in args or "old-loss" in args:
			clock_until("untouched hundred-unit reserve exhausted",func():return g.sim.failed,130.)
			print("M09_AIR_EXHAUST_TICKS ",g.sim.elapsed_ticks)
			assert(not g.sim.finished and g.sim.oxygen_remaining==0.0 and g.sim.elapsed_ticks==3000)
			if "report" in args:await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Воздух закончился","До Tunnel Transport не добрались.")
			print("M09_AIR_UNBUILT_LOSS_OK original hundred-unit reserve exhausted")
			quit();return
		if g.sim.resource_priority.has("frozen_grid_reserve"):
			# Keep one miner on a real reserve source while the others build.
			g.world.focus_cell(Vector2i(8,4),8.,-.7);g.world.render(g.sim,0.);cell(Vector2i(8,4),KEY_1)
			g.world.focus_cell(PLANT,8.,-.7);g.world.render(g.sim,0.)
		clock_until("air really below capacity",func():return g.sim.oxygen_remaining<92.,15.)
		# The existing compact authored prices stay unchanged. No prefetched materials.
		var ore:int=g.sim.ore;var ec:int=g.sim.crystals
		# Use an actual connected footprint; the refusal must be due to
		# the missing generator, rather than a disconnected placement.
		cell(PLANT,KEY_5)
		assert(not g.sim.structures.has(PLANT) and not g.sim.construction_sites.has(PLANT) and g.sim.message.contains("электростанцию"))
		assert(not g.sim.structures.has(AIR) and not g.sim.construction_sites.has(AIR) and [ore,ec]==[g.sim.ore,g.sim.crystals])
		cell(PLANT,KEY_3)
		if "old" not in args:assert(g.sim.construction_sites.has(PLANT) and not g.sim.structures.has(PLANT))
		clock_until("real M09 generator",func():return g.sim.structures.get(PLANT,{}).get("powered",false),45.)
		cell(AIR,KEY_5)
		if "old" in args:
			assert(g.sim.structures.get(AIR,{}).get("powered",false) and g.sim.oxygen_rate()==0.)
			var old_air:float=g.sim.oxygen_remaining
			for i in 90:g._process(1./30.)
			assert(g.sim.oxygen_remaining==old_air)
			key(KEY_F5);assert(not Save.read_slot().state.oxygen_economy)
			print("M09_AIR_OLD_SAVED instant buildings and powered station merely holds reserve at ",old_air)
			quit();return
		clock_until("first support shipment",func():return g.sim.construction_sites.get(AIR,{}).get("delivered",0)>0,30.)
		assert(not g.sim.structures.has(AIR) and g.sim.oxygen_rate()==-1.)
		key(KEY_F5)
		var data:=Save.read_slot()
		assert(data.state.oxygen_capacity==100. and data.state.construction_sites[AIR].delivered>0)
		for kind in ["missing","wrong_type","zero","different","capacity","staging"]:
			var corrupt:=data.duplicate(true)
			match kind:
				"missing":corrupt.state.resource_priority.erase("air_reference_crew")
				"wrong_type":corrupt.state.resource_priority.air_reference_crew=true
				"zero":corrupt.state.resource_priority.air_reference_crew=0
				"different":corrupt.state.resource_priority.air_reference_crew=2
				"capacity":corrupt.state.oxygen_capacity=150.
				"staging":corrupt.state.staged_build=true
			assert(Save._prepare(corrupt).is_empty(),kind)
		assert(g.hud._oxygen.tooltip_text.contains("-1.0"))

		print("M09_AIR_BUILD_COLD_SAVED ore/EC ",g.sim.ore,"/",g.sim.crystals," air ",g.sim.oxygen_remaining)
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m09")
	if "old-read" in args:
		var air:float=g.sim.oxygen_remaining
		assert(g.sim.structures[AIR].powered and g.sim.oxygen_rate()==0. and not g.sim.oxygen_economy)
		for f in 100:g._process(1./30.)
		assert(g.sim.oxygen_remaining==air)
		print("M09_AIR_LEGACY_CONTINUE_OK powered station holds exact old level")
		quit();return
	if "win" in args:
		assert(g.sim.structures[AIR].powered and g.sim.oxygen_remaining==100. and not g.sim.finished and not g.sim.recovered_vehicle)
		var target:Vector2i=g.sim.recover_cell
		cell(Vector2i(8,13),KEY_1)
		clock_until("first breach after powered support",func():return g.sim.revealed.has(Vector2i(17,14)),70.)
		assert(not g.sim.revealed.has(target))
		cell(Vector2i(17,14),KEY_1)
		clock_until("transport found but not reached",func():return g.sim.revealed.has(target),60.)
		assert(not g.sim.finished and not g.sim.recovered_vehicle)
		clock_until("physical recovery completes M09",func():return g.sim.finished,70.)
		assert(g.sim.workers.any(func(w):return w.cell==target) and g.sim.recovered_vehicle)
		if g.sim.resource_priority.has("frozen_grid_reserve") and g.sim.oxygen_remaining<100.:
			assert(g.sim.crystals==0 and not g.sim.structures[AIR].powered and g.sim.oxygen_remaining>0.,str([g.sim.crystals,g.sim.oxygen_remaining,g.sim.structures[AIR]]))
			print("M09_FOOT_VICTORY_AFTER_ZERO_POWER ",[g.sim.crystals,g.sim.oxygen_remaining,g.sim.elapsed_ticks])
		else:assert(g.sim.oxygen_remaining==100.)
		if "report" in args:await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Команда у транспорта","Шахтёры дошли до Tunnel Transport.")
		if "report" in args:
			input_click(g.hud._report_menu.get_global_rect().get_center());await process_frame
			await launch_row(4);g.set_process(false);g._process(0.)
			assert(g.current_id=="m05" and g.hud._recovery_name.is_empty() and not g.hud._victory.visible)
		print("M09_AIR_TRANSPORT_WIN_OK after two cold saves and real funded support, original physical victory only")
		quit();return
	assert("finish" in args and g.sim.construction_sites[AIR].delivered>0)
	if g.sim.resource_priority.has("frozen_grid_reserve"):
		var ore_face:=Vector2i(12,3)
		clock_until("original north gate exposes a real power crystal",func():return g.sim.revealed.has(ore_face),45.)
		g.world.focus_cell(ore_face,8.,-.7);g.world.render(g.sim,0.);cell(ore_face,KEY_1)
		g.world.focus_cell(AIR,8.,-.7);g.world.render(g.sim,0.)
	clock_until("real life support completed and powered after Continue",func():return g.sim.structures.get(AIR,{}).get("powered",false),110.)
	assert(is_equal_approx(g.sim.oxygen_rate(),7./3.) and not g.sim.finished)
	var saved_air:float=g.sim.oxygen_remaining
	for f in 90:g._process(1./30.)
	assert(g.sim.oxygen_remaining>saved_air+5. and g.hud._oxygen.tooltip_text.contains("+2.3"))
	await power_click()
	assert(not g.sim.structures[AIR].powered and is_equal_approx(g.sim.oxygen_rate(),-1.))
	var dark_air:float=g.sim.oxygen_remaining
	for f in 90:g._process(1./30.)
	assert(g.sim.oxygen_remaining<dark_air-2. and g.hud._oxygen.tooltip_text.contains("-1.0"))
	await power_click()
	assert(g.sim.structures[AIR].powered)
	clock_until("air restored to authored ceiling",func():return g.sim.oxygen_remaining==100.,90.)
	assert(is_equal_approx(g.sim.oxygen_rate(),0.) and not g.sim.finished and not g.sim.recovered_vehicle)
	key(KEY_F5);assert(Save.read_slot().state.oxygen_remaining==100.)
	print("M09_AIR_POWER_CYCLE_OK real physical build, recovery, loss, re-power; refill stopped at 100")
	quit()

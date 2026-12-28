extends "res://tests/campaign_field_belt_frontend_test.gd"
func go():
	await setup()
	if "m08_none" in OS.get_cmdline_user_args():
		assert(Campaign.entry("m08",g.completed).unlocked);await launch_row(7,true);g.set_process(false);g._process(0.)
		clock_until("all three shelters unopened",func():return g.sim.failed,115.)
		assert(g.sim.rescued==0 and g.sim.oxygen_remaining==0.)
		await preload("res://tests/support/recovery_report_checks.gd").verify(self,g,"Воздух закончился","Найдено шахтёров: 0 из 3.")
		print("M08_ZERO_RESCUE_REPORT_OK");quit();return
	assert(Campaign.entry("m20",g.completed).unlocked);await launch_row(19,true)
	g.set_process(false);g._process(0.)
	assert(g.sim.goal==0 and not g.sim.revealed.has(g.sim.hq_cell) and not g.sim.recovered_hq)
	clock_until("untouched scout never reaches HQ",func():return g.sim.failed,155.)
	assert(g.sim.oxygen_remaining==0.0 and not g.sim.finished and not g.sim.recovered_hq and not g.sim.revealed.has(g.sim.hq_cell))
	await preload("res://tests/support/expedition_story_checks.gd").show(self,g,"m20_loss")
	print("M20_UNREACHED_HQ_REPORT_OK");quit()

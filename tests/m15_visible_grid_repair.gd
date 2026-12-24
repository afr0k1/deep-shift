extends "res://tests/field_power_readout_test.gd"
const PLANT:=Vector2i(8,7)
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(14);g.set_process(false);g._process(0.)
	for x in range(4,8):cell(Vector2i(x,7),KEY_2)
	cell(PLANT,KEY_3);key(KEY_1);g._process(0.)
	assert(g.sim.structures[PLANT].powered)
	await inspect_cell(PLANT,"Есть питание","01-plant-live")
	clock_until("authored rockfall damages plant",func():return g.sim.structures[PLANT].get("integrity",100)<50,35.)
	assert(g.sim.structures[PLANT].integrity==30 and not g.sim.structures[PLANT].powered)
	await inspect_cell(PLANT,"нужен ремонт","02-crushed")
	cell(PLANT,KEY_1);await process_frame;g._process(0.);await process_frame
	assert(g.hud._repair.visible);input_click(g.hud._repair.get_global_rect().get_center());g._process(0.)
	assert(g.sim.workers.any(func(w):return w.state=="repairing"))
	clock_until("miner repairs actual damaged building",func():return g.sim.structures[PLANT].get("integrity",100)==100,35.)
	assert(g.sim.structures[PLANT].powered)
	await inspect_cell(PLANT,"Есть питание","03-repaired")
	print("M15_PHYSICAL_REPAIR_OK")
	g.queue_free();await process_frame;await process_frame;quit()

extends "res://tests/m24_empty_large_cutter.gd"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(23);g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and g.sim.ore==31 and g.sim.crystals==5)
	for order in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:act(order[0],Vector2i(order[1],order[2]))
	for n in 180:g._process(1./30.)
	assert(g.sim.structures.get(Vector2i(3,7),{}).get("powered",false) and g.sim.structures.get(Vector2i(2,7),{}).get("level",0)==2 and g.sim.structures.get(Vector2i(2,6),{}).get("powered",false))
	for c in [Vector2i(13,5),Vector2i(7,6),Vector2i(11,6),Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4),Vector2i(9,4),Vector2i(11,4)]:act("dig",c)
	clock_until("natural east gate survey",func():return g.sim.revealed.has(Vector2i(16,5)),45.)
	act("dig",Vector2i(22,5))
	clock_until("natural far east gate survey",func():return g.sim.revealed.has(Vector2i(24,5)),45.)
	for c in [Vector2i(1,9),Vector2i(2,10),Vector2i(16,5),Vector2i(24,5)]:
		if g.sim.piles.has(c):act("collect",c)
	for c in [Vector2i(15,6),Vector2i(17,6),Vector2i(19,6),Vector2i(21,6),Vector2i(23,2),Vector2i(25,2)]:act("dig",c)
	clock_until("actual two workshop ore and crystal reserves hauled",func():return g.sim.ore>=58 and g.sim.crystals>=14 and g.sim.workers.all(func(w):return w.state=="idle"),150.)
	print("REAL_SERVICE_MATERIALS stock=",g.sim.ore," EC=",g.sim.crystals," air=",g.sim.oxygen_remaining," buildings=",g.sim.structures.keys()," roads=",g.sim.roads)
	assert(g.sim.ore>=58 and g.sim.crystals>=14 and not g.sim.finished and not g.sim.failed)
	key(KEY_F5);quit()

extends "res://tests/m09_powered_ice_field_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(8,true);g.set_process(false);g._process(0.);var s=g.sim
	assert(s.elapsed_ticks<5)
	for p in [Vector2i(8,13),Vector2i(6,10),Vector2i(8,4)]:
		assert(s.revealed.has(p),str(p));await site09(p,KEY_1);assert(s.queued.has(p),str([p,s.message]))
	steps(4);print("START CREW ",s.workers.map(func(w):return [w.cell,w.target,w.state])," queued=",s.queued);assert(not s.collapse_sources[Vector2i(8,12)].warning and s.queued.size()==3)
	save09();print("M09_PCM_READY tick=",s.elapsed_ticks," crew=",s.workers.map(func(w):return [w.cell,w.target,w.state]));quit()

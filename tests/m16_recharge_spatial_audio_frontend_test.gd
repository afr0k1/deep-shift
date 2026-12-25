extends "res://tests/m16_laser_recharge_frontend_test.gd"
const CUE:="recharge_hum_loop"
func slots()->Array:return g.get("_service_loop_slots")[CUE]
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m16" and g.sim.crystals==1 and g.sim.discharged_crystals==0)
	var i:int=g.sim.workers.find_custom(func(w):return w.state=="recharging" and w.cargo=="discharged" and w.target==SEAM)
	assert(i>=0 and not slots().any(func(s):return s.voice.playing or s.level>.001))
	g.world.focus_cell(SEAM,7.0);g.world.render(g.sim,0.)
	var before:float=g.sim.workers[i].progress
	for n in 6:g._process(1./30.);g._sync_service_loops(1./30.)
	assert(g.sim.workers[i].progress>before and slots().filter(func(s):return s.voice.playing and s.worker==i).size()==1)
	var point:=Vector3(SEAM.x,.5,SEAM.y);var expected:Vector2=g.world.cam.unproject_position(point)
	var active:Dictionary=slots().filter(func(s):return s.voice.playing)[0]
	assert(active.site==SEAM and active.voice.position.distance_to(expected)<.01 and active.voice.stream==g._sound_bank.get_stream(CUE) and absf(active.level-minf(.85,.70*sqrt(g._world_audio_weight(point))))<.001)
	print("M16_RECHARGE_SPATIAL_ACTUAL seam=",SEAM," worker=",g.sim.workers[i].cell," source=",active.voice.position," aggregate=",active.level)
	key(KEY_ESCAPE);g._process(.2);assert(not slots().any(func(s):return s.voice.playing or s.level>.001));key(KEY_ESCAPE)
	var events:Array=[]
	g.sim.mechanism_audio_event.connect(func(c,cell):if c=="recharge_ready":events.append(cell))
	clock_until("physical discharged crystal is charged and carried back",func():return g.sim.workers[i].cargo=="crystal",20.)
	for n in 10:g._process(1./30.);g._sync_service_loops(1./30.)
	assert(not slots().any(func(s):return s.voice.playing or s.level>.001) and events==[SEAM])
	clock_until("physical charged crystal returns to store",func():return g.sim.crystals==2 and g.sim.workers[i].cargo.is_empty(),30.)
	assert(g.sim.discharged_crystals==0 and events==[SEAM])
	print("M16_RECHARGE_SPATIAL_REAL_OK one actual seam hum, pause, single discharge/recharge delivery 1->2, no stale voice")
	quit()

extends "res://tests/m11_standard_camera_playthrough.gd"
## Run with an earned M11 profile and RIDER_HZ=5/10/30. Ordinary menu,
## dock and training clicks from the shared playable M11 route are unchanged.
func clock_until(phase:String,done:Callable,seconds:float):
	if phase!="boat recovery":
		super(phase,done,seconds);return
	var hz:=int(OS.get_environment("RIDER_HZ"))
	if hz<=0:hz=30
	var n:=0;var moving:=0;var turns:=0;var total:=0.
	var before:=Vector2.INF;var last:=Vector2.ZERO
	while n<ceili(seconds*hz) and not done.call():
		g._process(1./hz);n+=1
		var ix:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
		if ix<0:continue
		var p:Vector2=g.sim.workers[ix].pos
		if before.is_finite() and before.distance_to(p)>.001:
			var dir:=before.direction_to(p)
			if not last.is_zero_approx() and dir.dot(last)<.8:turns+=1
			last=dir;moving+=1;total+=g.world._wake_strength
			if moving==12:
				var wash:float=g.world._wake_strength;var transform0:Vector4=g.world._wake_ship
				key(KEY_ESCAPE);assert(g.pause_menu.visible)
				for k in 6:g._process(1./hz)
				assert(p==g.sim.workers[ix].pos and is_equal_approx(g.world._wake_strength,wash) and g.world._wake_ship==transform0)
				key(KEY_ESCAPE);assert(not g.pause_menu.visible)
		before=p
	frame+=roundi(n*30./hz)
	var mean:=total/maxi(1,moving)
	assert(done.call() and turns>=1 and moving>=20)
	assert(mean>.39 and mean<.58,"Normal speed M11 wash should not saturate on slower displays: "+str(mean))
	print("RIDER_WASH_OK hz=",hz," moving=",moving," turns=",turns," mean=",mean)
func observe_step(phase:String,step:int):
	if phase=="14 stock" and step==45:assert(is_zero_approx(g.world._wake_strength))

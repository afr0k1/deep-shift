extends SceneTree
const Motion = preload("res://game/visual/industrial_motion.gd")
const Art = preload("res://game/visual/industrial_art.gd")
func _initialize():
	call_deferred("_test")
func _test():
	var motion := Motion.new()
	var art := Art.new()
	for kind in ["power_station","support_station","tool_store"]:
		var model := art.building(kind,true)
		root.add_child(model)
		var rotor = motion.attach(model,kind,true,Vector2i(1,6))
		assert(rotor != null and rotor.rotors.size() == (2 if kind=="support_station" else 1))
		var angle: float = rotor.radians
		var vapor_start: float = rotor.vapor_time
		if kind == "support_station":
			assert(rotor.vapor.size() == 6 and rotor.vapor[1].visible)
			assert(rotor.rotors[0].position.y < .34 and rotor.rotors[1].position.z > .38)
			assert(rotor.rotors[0].basis.z.normalized().y > .90)
		assert(rotor.velocity==0.0)
		rotor._process(.20)
		assert(rotor.radians!=angle and rotor.velocity>0.0 and rotor.velocity<=rotor.working_speed)
		if kind == "support_station": assert(rotor.vapor_time != vapor_start)
		var vapor_paused: float = rotor.vapor_time
		angle=rotor.radians
		motion.paused=true
		rotor._process(.25)
		assert(rotor.radians==angle and rotor.vapor_time==vapor_paused)
		motion.paused=false
		var empty := art.building(kind,false)
		root.add_child(empty)
		var stopped=motion.attach(empty,kind,false,Vector2i(1,6),rotor)
		assert(stopped.radians==angle and stopped.velocity==rotor.velocity)
		if kind == "support_station":
			assert(stopped.vapor_time==vapor_paused)
			for puff in stopped.vapor: assert(not puff.visible)
		var speed: float = stopped.velocity
		stopped._process(.10)
		assert(stopped.velocity<speed)
		stopped._process(2.)
		assert(stopped.velocity==0.0 and not stopped.is_processing())
		var again = motion.attach(model,kind,true,Vector2i(1,6))
		assert(again==rotor and model.get_child_count()==1)
		model.free()
		empty.free()
	var unknown:=Node3D.new()
	assert(motion.attach(unknown,"docks",true,Vector2i.ZERO)==null)
	unknown.free()
	print("INDUSTRIAL_MOTION_OK")
	quit()

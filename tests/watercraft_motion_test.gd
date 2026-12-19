extends SceneTree
const Motion:=preload("res://game/visual/watercraft_motion.gd")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	var rates:Array[float]=[]
	var speeds:Array[float]=[]
	for fps in [30,60,120]:
		var hull:=Node3D.new();root.add_child(hull)
		for name_ in ["PropellerLeft","PropellerRight","BowRamp"]:
			var n:=Node3D.new();n.name=name_;hull.add_child(n)
		var left:=hull.get_node("PropellerLeft") as Node3D
		var right:=hull.get_node("PropellerRight") as Node3D
		var ramp:=hull.get_node("BowRamp") as Node3D
		ramp.rotation.x=-.83
		for i in fps:
			# Actual simulation distance arrives at 30 Hz, not at render FPS.
			Motion.pose(hull,true,.05 if i%(fps/30)==0 else 0.0,0.0,1.0/fps,false,0.0,true)
		var rate:=float(left.get_meta("water_rpm"))
		rates.append(rate)
		speeds.append(float(hull.get_meta("water_speed")))
		assert(rate>33.0 and right.get_meta("water_rpm")< -33.0)
		var transform_before:=hull.transform
		var rot_before:=left.transform
		var wake_before:=float(hull.get_meta("water_wake"))
		assert(Motion.pose(hull,true,0.0,0.0,.4,true)==wake_before and hull.transform==transform_before and left.transform==rot_before)
		for i in fps*2:Motion.pose(hull,true,0.0,0.0,1.0/fps,false)
		assert(is_zero_approx(float(hull.get_meta("water_wake"))) and absf(float(left.get_meta("water_rpm")))<.02)
		Motion.transfer(hull,PI*.5)
		for i in fps/2:Motion.pose(hull,true,0.0,0.0,1.0/fps,false)
		assert(ramp.rotation.x>.40 and absf(angle_difference(hull.rotation.y,PI*.5))<.04)
		# A departure stows the ramp and resumes steering.
		for i in fps:Motion.pose(hull,true,1.5/fps,0.0,1.0/fps,false,0.0,true)
		assert(ramp.rotation.x<-.8 and absf(hull.rotation.y)<.01)
		hull.free()
	for rate in rates: assert(absf(rate-rates[0])<2.0)
	for speed in speeds:assert(absf(speed-speeds[0])<.17)
	print("WATERCRAFT_MOTION_OK counterrotating propellers at 30/60/120, freeze, coast-down, real transfer pose")
	quit()

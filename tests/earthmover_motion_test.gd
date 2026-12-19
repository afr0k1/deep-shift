extends SceneTree
const Motion:=preload("res://game/visual/earthmover_motion.gd")
func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	assert(Motion.scoop_angles(0)==Vector2.ZERO and Motion.scoop_angles(1)==Vector2.ZERO)
	var early:=Motion.scoop_angles(.28)
	var middle:=Motion.scoop_angles(.64)
	assert(absf(early.y)>absf(early.x) and middle.x<-.27 and middle.y<-.42)
	assert(Motion.dump_angle(0)==0 and Motion.dump_angle(1)==0)
	assert(is_equal_approx(Motion.dump_angle(.42),-.82) and is_equal_approx(Motion.dump_angle(.52),-.82))
	var results:Array[Vector2]=[]
	for fps in [30,60,120]:
		var rig:=Node3D.new()
		root.add_child(rig)
		var boom:=Node3D.new()
		boom.name="LoaderBoom"
		rig.add_child(boom)
		var blade:=Node3D.new()
		blade.name="Blade"
		boom.add_child(blade)
		for frame in fps/5:
			Motion.scoop_pose(rig,.64,true,1.0/fps,false)
		var captured:=Vector2(boom.rotation.x,blade.rotation.x)
		results.append(captured)
		Motion.scoop_pose(rig,0,false,.3,true)
		assert(Vector2(boom.rotation.x,blade.rotation.x)==captured)
		for frame in fps/2:
			Motion.scoop_pose(rig,0,false,1.0/fps,false)
		assert(is_zero_approx(boom.rotation.x) and is_zero_approx(blade.rotation.x))
		rig.free()
	for result in results:
		assert(result.distance_to(results[0])<.0001)
	print("EARTHMOVER_CURVES_OK early curl, delayed lift, bed dwell, 30/60/120 same, pause and settle")
	quit()

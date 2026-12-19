extends SceneTree
## Verify a native imported miner at simulation/update and idle/action boundaries.
const View:=preload("res://game/mine_view.gd")
const Sim:=preload("res://game/mine_sim.gd")
func _initialize() -> void:
	call_deferred("_test")
func _test():
	var view:=View.new()
	root.add_child(view)
	var s=Sim.new()
	s.load_mission({"rows":["........","BW....C.","........"],"goal":99})
	view.render(s)
	var unit:=view.miners[0]
	var suit:=unit.get_node("Suit") as Node3D
	var left:=suit.get_node("LegLeft") as Node3D
	var right:=suit.get_node("LegRight") as Node3D
	var arm_l:=suit.get_node("ArmLeft") as Node3D
	var arm_r:=suit.get_node("ArmRight") as Node3D
	assert(is_zero_approx(left.rotation.x) and is_zero_approx(arm_r.rotation.x))
	s.request_move(0,Vector2i(5,1))
	var leg_max:=0.0
	var arm_max:=0.0
	var sway_max:=0.0
	var held_phases:=0
	var have_positive:=false
	var have_negative:=false
	for i in 36:
		s.advance(Sim.STEP)
		view.render(s)
		var prev:=left.rotation.x
		var fade:=float(suit.get_meta("walk_phase"))
		view.render(s) # render again before a simulation tick
		assert(is_equal_approx(float(suit.get_meta("walk_phase")),fade))
		if absf(prev)>.2:
			assert(absf(left.rotation.x) >= absf(prev)*.95)
			held_phases+=1
		assert(is_equal_approx(left.rotation.x,-right.rotation.x))
		if absf(left.rotation.x)>.16:
			assert(arm_l.rotation.x*left.rotation.x < 0 and arm_r.rotation.x*right.rotation.x < 0)
		leg_max=maxf(leg_max,absf(left.rotation.x))
		arm_max=maxf(arm_max,absf(arm_r.rotation.x))
		sway_max=maxf(sway_max,absf(suit.position.x))
		have_positive=have_positive or left.rotation.x>.35
		have_negative=have_negative or left.rotation.x<-.35
	assert(leg_max > .58 and arm_max > .40 and sway_max > .014 and held_phases > 12 and have_positive and have_negative)
	for i in 35:
		s.advance(Sim.STEP)
		view.render(s)
		view.render(s)
	for i in 32: view.render(s)
	assert(absf(left.rotation.x)<.015 and absf(arm_r.rotation.x)<.015 and suit.position.is_equal_approx(Vector3.ZERO))
	# Existing C-grip drilling stays attached and takes priority over arm swing.
	s.action_at(Vector2i(6,1),"dig")
	for i in 6:
		s.advance(Sim.STEP)
		view.render(s)
	var drill:=suit.get_node_or_null("ArmRight/GripRight/DrillTool") as Node3D
	assert(drill!=null and drill.visible)
	for i in 28: view.render(s)
	assert(arm_r.rotation.x<-.38)
	# Held ore uses both elbows and the exact hand-based cargo anchor instead.
	s.workers[0].cargo="ore"
	s.workers[0].state="hauling"
	s.workers[0].path.assign([Vector2i(4,1)])
	s.advance(Sim.STEP)
	view.render(s)
	assert(unit.get_node("HandCargo").visible and float(unit.get_meta("handle_reach")) > .90)
	for i in 60: view.render(s)
	assert(unit.get_node("HandCargo").visible and arm_l.rotation.x<-.8 and arm_r.rotation.x<-.8)
	# No articulated walk joints propagate to independently seated vehicle drivers.
	s.workers[0].vehicle="small_digger"
	s.workers[0].state="idle"
	s.workers[0].cargo=""
	s.workers[0].path.clear()
	view.render(s)
	var sitter:=view.fleets[0].find_child("Driver",true,false) as Node3D
	assert(not suit.visible and is_equal_approx(sitter.get_node("LegLeft").rotation.x,-1.30))
	print("VISIBLE_MINER_WALK_OK leg=",leg_max," arm=",arm_max," sway=",sway_max," heldFrames=",held_phases)
	view.free()
	await process_frame
	quit()

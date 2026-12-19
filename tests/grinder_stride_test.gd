extends SceneTree
const View:=preload("res://game/mine_view.gd")
const Sim:=preload("res://game/mine_sim.gd")
const Walker:=preload("res://game/visual/grinder_walk_art.gd")
func _initialize()->void:call_deferred("go")
func go()->void:
	var world:=View.new()
	root.add_child(world)
	var sim:=Sim.new()
	sim.load_mission({"rows":["SSSSSSSSSS","SBW......S","S........S","SSSSSSSSSS"],"goal":99,"starting_vehicle":"granite_grinder"})
	world.render(sim,.05)
	var rig:Node3D=world.fleets[0]
	var l:Node3D=rig.find_child("FootLeft",true,false)
	var r:Node3D=rig.find_child("FootRight",true,false)
	var lr:Transform3D=l.get_meta("grinder_rest")
	var rr:Transform3D=r.get_meta("grinder_rest")
	var initial_phase:float=rig.get_meta("grinder_stride_phase")
	var min_l_y:=INF
	var min_r_y:=INF
	var max_l_y:=0.0
	var max_r_y:=0.0
	var forward_span:=0.0
	var seen_left:=false
	var seen_right:=false
	sim.request_move(0,Vector2i(7,1))
	# Actual simulation route: gather alternation, lift and travel from rig.
	for i in 50:
		sim.advance(.025)
		world.render(sim,.025)
		var l_lift:float=l.position.y-lr.origin.y
		var r_lift:float=r.position.y-rr.origin.y
		min_l_y=minf(min_l_y,l_lift);min_r_y=minf(min_r_y,r_lift)
		max_l_y=maxf(max_l_y,l_lift);max_r_y=maxf(max_r_y,r_lift)
		forward_span=maxf(forward_span,absf(l.position.z-lr.origin.z))
		seen_left=seen_left or l_lift>.025 and r_lift<.001
		seen_right=seen_right or r_lift>.025 and l_lift<.001
		var phase:float=rig.get_meta("grinder_stride_phase")
		world.render(sim,.005)
		assert(is_equal_approx(phase,float(rig.get_meta("grinder_stride_phase"))))
	assert(seen_left and seen_right and min_l_y>=-.00001 and min_r_y>=-.00001 and max_l_y>.03 and max_r_y>.03 and forward_span>.10)
	assert(not is_equal_approx(initial_phase,float(rig.get_meta("grinder_stride_phase"))))
	# Pause freezes current articulated ski pose, then the actual path resumes.
	world.animation_paused=true
	var frozen_l:=l.transform
	var frozen_r:=r.transform
	var phase_before:float=rig.get_meta("grinder_stride_phase")
	for i in 10:world.render(sim,.06)
	assert(l.transform.is_equal_approx(frozen_l) and r.transform.is_equal_approx(frozen_r) and is_equal_approx(phase_before,float(rig.get_meta("grinder_stride_phase"))))
	world.animation_paused=false
	for i in 180:
		sim.advance(.025)
		world.render(sim,.025)
	for i in 30:world.render(sim,.025)
	assert(sim.workers[0].cell==Vector2i(7,1) and sim.workers[0].state=="idle")
	assert(l.transform.is_equal_approx(lr) and r.transform.is_equal_approx(rr))
	print("GRINDER_STRIDE_OK actual world route, alternating grounded skis, no idle slide, pause and render-frame invariants")
	quit()

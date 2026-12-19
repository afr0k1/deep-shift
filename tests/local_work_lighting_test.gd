extends SceneTree
const RIG := preload("res://game/visual/mine_lighting.gd")
class FakeSim extends RefCounted:
	var width=10
	var fog_enabled=true
	var revealed := {Vector2i(1,1):true,Vector2i(2,1):true,Vector2i(0,0):true}
	var cells := {Vector2i(2,1):"ore",Vector2i(4,4):"wall",Vector2i(6,1):"lava"}
	var workers := [
		{"cell":Vector2i(1,1),"target":Vector2i(2,1),"pos":Vector2(1.0,1.0),"vehicle":"","path":[],"state":"digging","progress":.4},
		{"cell":Vector2i(0,0),"target":Vector2i(0,0),"pos":Vector2(0,0),"vehicle":"","path":[],"state":"idle","progress":0.0},
		{"cell":Vector2i(4,5),"target":Vector2i(4,4),"pos":Vector2(4,5),"vehicle":"","path":[],"state":"digging","progress":.4}]
	var structures := {}
func _initialize():
	call_deferred("_verify")
func _verify():
	var cam := Camera3D.new()
	root.add_child(cam)
	var rig := RIG.new()
	root.add_child(rig)
	rig.setup(cam)
	var sim := FakeSim.new()
	for q in ["low","medium","high"]:
		rig.set_quality(q)
		rig.set_local_pools(false)
		rig.render(sim,0)
		assert(is_equal_approx(rig._env.ambient_light_energy,.39) and is_equal_approx(rig._key.light_energy,.78))
		assert(rig._signatures.is_empty())
		rig.set_local_pools(true)
		rig.render(sim,0)
		assert(rig._signatures.size()==2)
		assert(rig._signatures[0][0].x>1.0 and rig._signatures[0][0].x<2.0)
		assert(rig._signatures[0][2]>1.)
		sim.workers[0].progress=.5
		rig.render(sim,0)
		assert(rig._signatures[0][2]<1.)
		sim.workers[0].progress=.4
	rig.set_quality("low")
	var plant := Vector2i(1,1)
	sim.structures[plant] = {"kind":"power_station","powered":true}
	for surveyed_lava in [Vector2i(1,5),Vector2i(7,5)]:
		sim.cells[surveyed_lava] = "lava"
		sim.revealed[surveyed_lava] = true
	rig.set_local_pools(true)
	rig.render(sim,1)
	assert(rig._signatures.size() == 3)
	assert(rig._signatures.any(func(lamp): return lamp[0].is_equal_approx(Vector3(plant.x,.82,plant.y))))
	assert(not rig._signatures.any(func(lamp): return Vector2(lamp[0].x,lamp[0].z).is_equal_approx(Vector2(6,1))))
	print("LOCAL_WORK_LIGHTING_OK: reversible, visible-only work pulses and protected low-quality base lighting.")
	quit()

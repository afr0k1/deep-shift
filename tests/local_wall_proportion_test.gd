extends SceneTree
const View := preload("res://game/mine_view.gd")
class Sim:
	var width := 9
	var height := 9
	var fog_enabled := false
	var revealed := {}
	var cells := {}
	var roads := {}
	var structures := {}
	var workers := []
	var queued := []
	var construction_sites := {}
	var base := Vector2i(1,1)
func _initialize():
	call_deferred("_exercise")
func _exercise():
	var v := View.new()
	root.add_child(v)
	var s := Sim.new()
	for x in range(s.width):
		for z in range(s.height):
			s.cells[Vector2i(x,z)] = "floor"
	var job := Vector2i(4,4)
	var front := Vector2i(4,5)
	var behind := Vector2i(4,3)
	var side := Vector2i(2,5)
	for c in [job,front,behind,side]:
		s.cells[c] = "wall"
	var foot := Vector2i(7,6)
	s.workers.append({"cell":foot,"pos":Vector2(foot),"vehicle":"granite_grinder","state":"idle","cargo":"","target":Vector2i(-1,-1)})
	v.render(s)
	var view_eye := Vector3(4,6.2,12.0)
	v.cam.position = view_eye
	v.cam.look_at(Vector3(4,0.65,4))
	v.refresh_cutaway()
	assert(v._wall_height(front) > 2.0)
	assert(v._pick(v.cam.unproject_position(Vector3(front.x,1.78,front.y))) == front)
	assert(v._wall_cutaway.is_empty())
	s.queued.append(job)
	v.render(s)
	assert(v._wall_cutaway.has(front) and v._wall_height(front) < 0.96)
	assert(v._wall_height(job) > 2.0 and v._wall_height(behind) > 2.0 and v._wall_height(side) > 2.0)
	assert(v._pick(v.cam.unproject_position(Vector3(job.x,1.3,job.y))) == job)
	var tank: Node3D = v.fleets[0]
	var bounds: AABB = v._local_mesh_bounds(tank,tank.transform,true)
	assert(bounds.size.y > 1.16 and bounds.size.x < 1.0 and bounds.size.z > 1.8)
	# A commissioned machine should remain visible behind local walls after
	# selection, even with no queued excavation targets at all.
	s.queued.clear()
	s.cells[job] = "floor"
	s.workers[0].cell = job
	s.workers[0].pos = Vector2(job)
	v.selected_vehicle = 0
	v.render(s)
	assert(v._wall_cutaway.has(front) and v._wall_height(front) < 1.15)
	assert(v._wall_height(behind) > 2.0 and v._wall_height(side) > 2.0)
	v.selected_vehicle = -1
	s.structures[job] = {"kind":"support_station","powered":true,"level":1}
	v.selected_structure = job
	v.render(s)
	assert(v._structure_selector.visible and v._wall_cutaway.has(front))
	s.fog_enabled = true
	for c in s.cells:
		if c != front: s.revealed[c] = true
	v.render(s)
	assert(v.kinds[front] == "fog" and not v._wall_cutaway.has(front))
	assert(not v.terrain.has(front), "covered cells have no independent visible meshes")
	s.queued.clear()
	v.selected_vehicle = -1
	v.selected_structure = Vector2i(-1,-1)
	s.fog_enabled = false
	v.render(s)
	assert(v._wall_height(front) > 2.0 and v._wall_cutaway.is_empty() and not v._structure_selector.visible)
	print("TALL_LOCAL_WALL_HIT_TARGETED_CUTAWAY_FOG_SCALE_OK")
	quit()

extends SceneTree

const Cavern := preload("res://game/visual/cavern_art.gd")
const View := preload("res://game/mine_view.gd")
const Sim := preload("res://game/mine_sim.gd")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test_scale")

func _test_scale() -> void:
	var cave := Cavern.new()
	for mask in range(16):
		var on := cave.road(true,mask) as MeshInstance3D
		var off := cave.road(false,mask) as MeshInstance3D
		var bounds := on.mesh.get_aabb()
		assert(bounds == off.mesh.get_aabb(), "power does not change the path footprint")
		var tips := [-bounds.position.z, bounds.end.x, bounds.end.z, -bounds.position.x]
		for dir in range(4):
			assert(is_equal_approx(tips[dir],.5) if mask & (1 << dir) else is_equal_approx(tips[dir],.429),
				"only an actual bridge reaches the edge beyond the octagonal plate")
		assert(bounds.end.y < .055, "the deck remains close to the floor")
		var aa := on.mesh.surface_get_arrays(0)
		var bb := off.mesh.surface_get_arrays(0)
		assert(aa[Mesh.ARRAY_VERTEX] == bb[Mesh.ARRAY_VERTEX])
		for index in aa[Mesh.ARRAY_COLOR].size():
			if aa[Mesh.ARRAY_COLOR][index].a <= .1:
				assert(aa[Mesh.ARRAY_COLOR][index] == bb[Mesh.ARRAY_COLOR][index],
					"charging the edge cannot recolor the center or body")
		assert(_shows_power(on.mesh) and not _shows_power(off.mesh))
		on.free()
		off.free()

	for kind in ["ore","crystal"]:
		for mask in range(16):
			var tile := cave.tile_with_neighbors(kind,7,mask) as MeshInstance3D
			var mineral := tile.mesh.surface_get_arrays(tile.mesh.get_surface_count()-1)
			var points: PackedVector3Array = mineral[Mesh.ARRAY_VERTEX]
			assert(not points.is_empty())
			for p in points:
				assert(absf(p.x)<=.499 and absf(p.z)<=.499 and p.y>=.020 and p.y<=1.611)
			if mask==0:
				for axis: Vector3 in Cavern.AXES:
					var face_hits := 0
					for p in points:
						if p.dot(axis)>.20 and p.y>.19 and p.y<.76: face_hits+=1
					assert(face_hits>0,"all exposed faces carry mineral detail")
			tile.free()

	var view := View.new()
	root.add_child(view)
	var sim := Sim.new()
	sim.load_mission(Campaign.LEGACY_T07)
	view.render(sim)
	assert(view.get_node_or_null("CavernRim") == null)
	var cover: MeshInstance3D = view.get("_unknown_cap")
	assert(cover != null and cover.mesh != null)
	var extent := cover.mesh.get_aabb()
	assert(extent.position.x < -100 and extent.position.z < -100)
	assert(extent.end.x > sim.width + 100 and extent.end.z > sim.height + 100)
	var base_cell: Vector2i = sim.base
	var base: Dictionary = view.buildings[base_cell]
	assert(base.node.get_child(0).scale.y > 1.15 and base.get("bounds") is AABB)
	var view_target := Vector3(base_cell.x,.30,base_cell.y)
	view.cam.position = view_target + Vector3(0,8,12)
	view.cam.look_at(view_target)
	view.refresh_cutaway()
	assert(cover.visible)
	view.cam.position = view_target + Vector3(0,8,-12)
	view.cam.look_at(view_target)
	view.refresh_cutaway()
	assert(cover.visible and view.get("_unknown_cap") == cover)
	assert(view._pick(view.cam.unproject_position(Vector3(base_cell.x,.25,base_cell.y))) == base_cell)
	print("CONTINUOUS_CAVERN_PICK_AND_16_DECK_MASKS_OK")
	quit(0)

func _shows_power(mesh: Mesh) -> bool:
	for i in mesh.get_surface_count():
		for color in mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]:
			if color.a > 0.1:
				return true
	return false

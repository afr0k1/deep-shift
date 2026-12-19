extends SceneTree

const FenceArt := preload("res://game/visual/fence_art.gd")

func _initialize() -> void:
	var author := FenceArt.new()
	for on in [false,true]:
		var art := author.fence(on)
		var bounds := AABB()
		for piece in art.find_children("*","MeshInstance3D",true,false):
			var local_box: AABB = piece.transform * piece.get_aabb()
			if piece.get_parent().name == "Arc":
				assert(on)
			else:
				assert(local_box.position.x >= .267 - .001 if piece.position.x > 0 else local_box.end.x <= -.267 + .001)
			bounds = local_box if not bounds.has_volume() else bounds.merge(local_box)
		assert(bounds.position.is_equal_approx(Vector3(-.4715,.0005,-.125)))
		assert(bounds.end.is_equal_approx(Vector3(.4715,.5375,.125)))
		assert(art.find_children("CeramicJacket*","MeshInstance3D",true,false).size()==2)
		var jacket := art.get_node("CeramicJacketLeft") as MeshInstance3D
		var arr := jacket.mesh.surface_get_arrays(0)
		var toward := 0.0
		for i in arr[Mesh.ARRAY_VERTEX].size():
			var vert: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
			var normal: Vector3 = arr[Mesh.ARRAY_NORMAL][i]
			toward += normal.dot(Vector3(vert.x,0,vert.z))
		print("ceramic outward normal sum ",toward)
		assert(toward > 0)
		assert(art.has_node("Arc") == on)
		art.free()
	print("FENCE_ART_PROFILE_OK unchanged outer bounds/center aisle/powered arc")
	quit(0)

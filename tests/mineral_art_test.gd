extends SceneTree
## Inspect the cached specimen geometry and ensure no wall mineral changes footprint.
const Art := preload("res://game/visual/pile_art.gd")
const Walls := preload("res://game/visual/cavern_art.gd")
const Charge := preload("res://game/visual/recharge_seam_art.gd")

func _initialize() -> void:
	var art := Art.new()
	for kind in ["ore","crystal"]:
		var specimen := art.carried(kind)
		var copy := art.carried(kind)
		assert(specimen.mesh == copy.mesh)
		var boxes := specimen.get_aabb()
		assert(boxes.has_volume() and boxes.size.x < .32 and boxes.size.y < .29)
		assert(_faces(specimen.mesh) > 85 and _faces(specimen.mesh) < 510)
		var material := specimen.mesh.surface_get_material(0)
		if kind == "crystal":
			assert(specimen.mesh.get_surface_count() == 5)
			assert(absf(boxes.size.y-.1825) < .001 and absf(boxes.get_center().y) < .006)
			assert(material is StandardMaterial3D and material.emission_enabled)
			assert(material.albedo_color.g > material.albedo_color.r and material.albedo_color.r > material.albedo_color.b)
		else:
			assert(material is ShaderMaterial)
		specimen.free()
		copy.free()
	var wall := Walls.new()
	for kind in ["ore","crystal"]:
		for mask in [0,5,10,15]:
			for seed_ in [0,13,35]:
				var node := wall.tile_with_neighbors(kind,seed_,mask) as MeshInstance3D
				assert(node.get_aabb().has_volume())
				var authored: Array = node.mesh.surface_get_arrays(node.mesh.get_surface_count()-1)
				for v in authored[Mesh.ARRAY_VERTEX]:
					assert(absf(v.x) <= .501 and absf(v.z) <= .501)
				assert(_faces(node.mesh) < 3000)
				node.free()
	for seed_ in 11:
		var mixed := art.pile(8,7,seed_) as MeshInstance3D
		assert(mixed.get_aabb().has_volume() and mixed.get_aabb().size.y < .55)
		assert(mixed.mesh.get_surface_count() <= 12 and _faces(mixed.mesh) < 3900)
		mixed.free()
	var recharge := Charge.new()
	var charged := recharge.create_crystal(false) as MeshInstance3D
	var spent := recharge.create_crystal(true) as MeshInstance3D
	assert(charged.mesh != spent.mesh and _faces(charged.mesh) >= 100 and _faces(spent.mesh) >= 100)
	assert(charged.get_aabb() == spent.get_aabb())
	assert(absf(charged.get_aabb().size.y-.1872) < .001)
	assert(absf(charged.get_aabb().position.y) < .01)
	for i in charged.mesh.get_surface_count():
		assert(charged.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] == spent.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	var spent_color: Color = spent.mesh.surface_get_material(0).albedo_color
	assert(spent_color.b > spent_color.r and spent_color.r > spent_color.g)
	charged.free()
	spent.free()
	print("MINERAL_ART_OK: separate mineral meshes, shade and triangle budgets, safe wall bounds and battery forms")
	quit(0)

func _faces(mesh: Mesh) -> int:
	var total := 0
	for i in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(i)
		var indices: PackedInt32Array = PackedInt32Array() if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX]
		total += int((indices.size() if not indices.is_empty() else a[Mesh.ARRAY_VERTEX].size())/3.0)
	return total

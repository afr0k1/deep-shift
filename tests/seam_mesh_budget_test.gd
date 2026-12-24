extends SceneTree
## Every cached vein shape, not just the three seeds in mineral_art_test.
const CavernArt := preload("res://game/visual/cavern_art.gd")
func _initialize() -> void:
	var art := CavernArt.new()
	var invalid: Array[String] = []
	for kind: String in ["ore", "crystal"]:
		var maximum := 0
		for mask in 16:
			for variant in 9:
				var tile := art.tile_with_neighbors(kind,variant,mask) as MeshInstance3D
				var next := art.tile_with_neighbors(kind,variant+9,mask) as MeshInstance3D
				var mesh := tile.mesh as ArrayMesh
				if mesh!=next.mesh or mesh.get_surface_count()!=3 or not tile.has_meta("pick_height"):
					invalid.append("%s/%d/%d missing cached/pickable surfaces" % [kind, mask, variant])
				var count:=0
				for surface in mesh.get_surface_count():
					var indices:int=mesh.surface_get_array_index_len(surface)
					count+=int((indices if indices>0 else mesh.surface_get_array_len(surface))/3.0)
				maximum=maxi(maximum,count)
				if count>=3000:
					invalid.append("%s/%d/%d: %d" % [kind, mask, variant, count])
				# An isolated outcrop is still one impassable square. No matrix
				# surface may occupy a neighbouring floor or fog cell.
				var host:PackedVector3Array=mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
				for v in host:
					if maxf(absf(v.x),absf(v.z))>.501:
						invalid.append("%s/%d/%d host escaped allocated cell"%[kind,mask,variant])
						break
				var authored:PackedVector3Array=mesh.surface_get_arrays(2)[Mesh.ARRAY_VERTEX]
				if authored.is_empty():invalid.append("%s missing visible mineral"%kind)
				for v in authored:
					if absf(v.x)>.501 or absf(v.z)>.501:
						invalid.append("%s escaped allocated cell"%kind)
						break
				tile.free();next.free()
		print("SEAM_BUDGET kind=",kind," peak triangles=",maximum)
	if not invalid.is_empty():
		printerr("SEAM_BUDGET_FAIL: ",invalid.size()," invalid variants, first: ",invalid[0]);quit(1)
	else:
		print("SEAM_BUDGET_OK all 288 distinct cached tile variants, clickable and within footprint");quit(0)

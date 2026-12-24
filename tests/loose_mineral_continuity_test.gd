extends SceneTree
## Picking one material removes only its last visible specimen. Other pieces do not jump.
const Art := preload("res://game/visual/pile_art.gd")
const View := preload("res://game/visual/pile_view.gd")
class Mine extends RefCounted:
	var piles := {}
	var cells := {}
	var fog_enabled := false
	var revealed := {}

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var art := Art.new()
	for seed_ in 11:
		for counts in [[8,7,7,7],[2,2,2,1],[1,3,0,3],[3,1,3,0],[20,12,19,12]]:
			var initial := art.pile(counts[0],counts[1],seed_) as MeshInstance3D
			var picked := art.pile(counts[2],counts[3],seed_) as MeshInstance3D
			assert(initial.get_aabb().has_volume() and initial.get_aabb().size.y<.55)
			assert(initial.mesh.get_surface_count()<=12 and initial.mesh.get_faces().size()/3<3900)
			var old := _surfaces(initial.mesh)
			var remaining := _surfaces(picked.mesh)
			for mat in remaining:
				var verts: PackedVector3Array = remaining[mat]
				var oldverts: PackedVector3Array = old[mat]
				if oldverts.slice(0,verts.size()) != verts:
					printerr("LOOSE_MINERAL_JUMP: retained vertices moved for ",counts," seed=",seed_)
					quit(1)
					return
			initial.free()
			picked.free()
	# The previous mesh must be invisible immediately, not at the frame-end deletion.
	var sim := Mine.new()
	var view := View.new()
	root.add_child(view)
	var cell := Vector2i(1,1)
	sim.piles[cell] = {"ore":2,"crystal":2}
	view.render(sim)
	var old_model: Node3D = view._nodes[cell]
	sim.piles[cell].ore -= 1
	view.render(sim)
	var replacement: Node3D = view._nodes[cell]
	if old_model == replacement or old_model.is_visible_in_tree() or not replacement.is_visible_in_tree():
		printerr("LOOSE_MINERAL_DUPLICATE: both counts can appear in the same frame")
		quit(1)
		return
	sim.fog_enabled = true
	view.render(sim)
	assert(not replacement.visible and not view._nodes.has(cell))
	view.free()
	print("LOOSE_MINERAL_CONTINUITY_OK: mixed/single/capped batches retain exact vertices; one visible pile per frame; fog preserved")
	quit(0)

func _surfaces(mesh: Mesh) -> Dictionary:
	var surfaces := {}
	for i in mesh.get_surface_count():
		surfaces[mesh.surface_get_material(i)] = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
	return surfaces

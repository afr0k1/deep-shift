extends SceneTree
## Native terrain sync regression: no graphics driver required.
const View := preload("res://game/mine_view.gd")
const Sim := preload("res://game/mine_sim.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var sim := Sim.new()
	var view := View.new()
	root.add_child(view)
	var mission := {"rows": ["SSSSSSSS", "SBW#..LS", "S...~~LS", "SSSSSSSS"], "goal": 9, "fog": true}
	var wall := Vector2i(3, 1)
	var shore := Vector2i(4, 2)
	var water := Vector2i(5, 2)
	sim.load_mission(mission)
	sim.fog_enabled = true
	sim.revealed[wall] = true
	sim.revealed[shore] = true
	view.render(sim)
	assert(view.kinds[wall] == "wall" and view.kinds[water] == "fog")
	var old_wall: Node3D = view.terrain[wall]
	assert(not view._sync_static_terrain(sim, false), "identical state skips static sync")
	assert(view.terrain[wall] == old_wall)
	var shore_mask: int = view.topology[shore]
	sim.revealed[water] = true
	assert(view._sync_static_terrain(sim, false))
	assert(view.kinds[water] == "water" and view.topology[shore] != shore_mask)
	sim.cells[wall] = "floor"
	view.render(sim)
	assert(view.kinds[wall] == "floor" and view.terrain[wall] != old_wall)
	sim.cells[wall] = "rubble"
	sim.rubble_depth[wall] = 1
	view.render(sim)
	assert(view.kinds[wall] == "rubble" and view._rubble_tiers[wall] == 1)
	sim.rubble_depth[wall] = 3
	view.render(sim)
	assert(view._rubble_tiers[wall] == 3)
	assert(not view._sync_static_terrain(sim, false))
	sim.fog_enabled = false
	view.render(sim)
	assert(view.kinds[Vector2i.ZERO] == "solid_rock")
	sim.revealed.clear()
	assert(not view._sync_static_terrain(sim, false), "fog-off reveal metadata must not invalidate")

	# Match main's restart and checkpoint resume path: same view/object/dimensions.
	sim.load_mission(mission)
	sim.fog_enabled = true
	sim.revealed[wall] = true
	view.reset_framing()
	view.render(sim)
	assert(view.kinds[wall] == "wall" and view.kinds[water] == "fog")
	var restarted_wall: Node3D = view.terrain[wall]
	view.reset_framing()
	view.render(sim)
	assert(view.terrain[wall] != restarted_wall, "explicit fresh render must rebuild even with exact contents")
	assert(not view._sync_static_terrain(sim, false))
	print("TERRAIN_SYNC_OK")
	quit()

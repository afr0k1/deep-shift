extends SceneTree
## Native foot-drill impacts as the worker walks, starts drilling, and stops.
const View := preload("res://game/mine_view.gd")
const Sim := preload("res://game/mine_sim.gd")
const FACE := Vector2i(5,1)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var view := View.new()
	root.add_child(view)
	var s=Sim.new()
	s.load_mission({"rows":["........","BW...C..","........"],"goal":99})
	view.render(s)
	s.action_at(FACE,"dig")
	s.advance(Sim.STEP)
	view.render(s)
	assert(not s.workers[0].path.is_empty() and view._miner_drill_fx._active.is_empty())
	for i in 120:
		s.advance(Sim.STEP)
		view.render(s)
		if view._miner_drill_fx._active.has(0):
			break
	assert(s.workers[0].state == "digging" and s.workers[0].path.is_empty())
	assert(view._miner_drill_fx._active.has(0))
	var hit: Dictionary = view._miner_drill_fx._active[0]
	var age_slot: int = hit.slot
	var pool: Dictionary = hit.groups[age_slot % 2]
	var contact: Vector3 = pool.impact
	assert(absf(contact.x-(FACE.x-.515)) < .003 and absf(contact.z-FACE.y)<.30 and contact.y>.19)
	assert(pool.outward.is_equal_approx(Vector3.LEFT))
	assert(pool.chips[0].visible and pool.dust[0].visible)
	var initial: Vector3 = pool.chips[0].position
	for i in 8: view.render(s)
	assert(hit.slot == age_slot and pool.age > .025)
	assert(pool.chips[0].position.x < initial.x)
	for i in 7:
		s.advance(Sim.STEP)
		view.render(s)
	assert(hit.slot > age_slot)
	var first: Node3D = hit.node
	s.fog_enabled = true
	s.revealed.erase(FACE)
	s.revealed[s.workers[0].cell] = true
	view.render(s)
	assert(view._miner_drill_fx._active.is_empty() and not first.visible and first.is_queued_for_deletion())
	s.revealed[FACE] = true
	view.render(s)
	assert(view._miner_drill_fx._active.has(0))
	s.workers[0].vehicle = "small_digger"
	view.render(s)
	assert(view._miner_drill_fx._active.is_empty())
	view.set_frozen_geology(true)
	for face in ["#", "C"]:
		s.load_mission({"rows":["........", "BW..." + face + "..", "........"], "goal":99})
		view.reset_framing()
		view.render(s)
		s.action_at(FACE, "dig")
		for i in 120:
			s.advance(Sim.STEP)
			view.render(s)
			if view._miner_drill_fx._active.has(0):
				break
		assert(view._miner_drill_fx._active.has(0))
		var burst: Dictionary = view._miner_drill_fx._active[0]
		var group: Dictionary = burst.groups[burst.slot % 2]
		var chips: Array[StandardMaterial3D] = view._miner_drill_fx._ice if face == "#" else view._miner_drill_fx._stone
		assert(group.chips[0].material_override == chips[0])
		var tint: Vector3 = group.dust[0].material_override.get_shader_parameter("tint")
		assert(tint.is_equal_approx(Vector3(.68,.77,.84) if face == "#" else Vector3(.84,.80,.73)))
	view.free()
	await process_frame
	print("NATIVE_HAND_DRILL_CONTACT_POWDER_CHIPS_OK")
	quit()

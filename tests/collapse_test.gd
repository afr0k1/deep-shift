extends SceneTree
const Sim = preload("res://game/mine_sim.gd")

func _initialize() -> void:
	var s = Sim.new()
	var wall := Vector2i(1,1)
	var target := Vector2i(2,0)
	var data := {"rows":["BW..", ".###"], "goal":9, "excavation_rubble":true,
		"collapse_sources":[{"source":wall,"target":target,"delay":1.5,"interval":1.2,"bursts":2}]}
	s.load_mission(data)
	s.fog_enabled = true
	s.advance(3.0)
	assert(s.rubble_depth.is_empty() and not s.collapse_sources[wall].warning)
	s.revealed[wall] = true
	s.advance(0.6)
	assert(s.collapse_sources[wall].warning and s.rubble_depth.is_empty())
	s.advance(0.95)
	assert(s.rubble_depth[target] == 1 and s.workers[0].stun > 0.0)
	s.advance(1.4)
	assert(s.rubble_depth[target] == 2 and s.collapse_sources[wall].bursts == 0)
	s.action_at(target, "dig")
	for i in range(90):
		s.advance(Sim.STEP)
		if s.rubble_depth.get(target, 0) == 1:
			break
	assert(s.rubble_depth[target] == 1 and s.queued.has(target))
	s.advance(3.0)
	assert(s.cells[target] == "floor" and not s.rubble_depth.has(target))
	s.load_mission(data)
	s.action_at(wall, "reinforce")
	s.advance(5.0)
	assert(s.reinforced_walls[wall] and s.rubble_depth.is_empty())
	s.action_at(wall, "dig")
	s.advance(5.0)
	assert(not s.collapse_sources.has(wall) and s.rubble_depth[wall] == 1)
	# Protecting a scripted objective is equivalent to clearing it, not a soft-lock.
	s.load_mission({"rows": ["BW.C", ".###"], "goal": 1, "require_landslide_clear": true,
		"landslide_source": wall, "landslide_cell": target, "excavation_rubble": true,
		"collapse_sources": [{"source": wall, "target": target, "delay": 4.0, "bursts": 2}]})
	s.fog_enabled = false
	s.action_at(wall, "reinforce")
	s.advance(1.3)
	s.action_at(Vector2i(3,0), "dig")
	s.advance(8.0)
	assert(s.finished and s.cells[target] == "floor" and s.collapse_sources[wall].bursts == 2)
	print("PASS: warning, hidden wall, finite repeated rubble, staged clearance, worker slowdown and reinforcement")
	quit()

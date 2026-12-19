extends SceneTree
# Test the real m09 warning/cave-in events, with temporary visibility/occupancy fixtures.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const WALL := Vector2i(8,12)
const TARGET := Vector2i(7,13)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m09")
	var hits := []
	game.sim.excavation_sound.connect(func(cue, cell):
		if cue == "cave_in": hits.append(cell))
	assert(game.world._collapse_warnings.is_empty())
	assert(_advance_until(game,func(): return game.sim.collapse_sources[WALL].warning))
	var mark: Node3D = game.world._collapse_warnings[WALL]
	var landing := mark.get_node("RockfallRunout") as Node3D
	assert(landing.is_visible_in_tree() and landing.is_set_as_top_level())
	assert(Vector2(landing.global_position.x, landing.global_position.z) == Vector2(TARGET))
	assert(landing.get_children().all(func(n): return n is MeshInstance3D))
	assert(landing.get_children().size() == 8 and hits.is_empty())
	# A dark landing tile, a road, a building and an unfinished foundation never get a bracket.
	game.sim.revealed.erase(TARGET)
	game.world.render(game.sim)
	assert(not landing.is_visible_in_tree())
	game.sim.revealed[TARGET] = true
	game.world.render(game.sim)
	assert(landing.is_visible_in_tree())
	for blocked in [game.sim.roads, game.sim.structures, game.sim.construction_sites]:
		blocked[TARGET] = true
		game.world._sync_collapse(game.sim)
		assert(not landing.is_visible_in_tree())
		blocked.erase(TARGET)
		game.world._sync_collapse(game.sim)
		assert(landing.is_visible_in_tree())
	game.sim.revealed.erase(WALL)
	game.world.render(game.sim)
	assert(not game.world._collapse_warnings.has(WALL) and not landing.is_visible_in_tree())
	game.sim.revealed[WALL] = true
	game.world.render(game.sim)
	mark = game.world._collapse_warnings[WALL]
	landing = mark.get_node("RockfallRunout")
	assert(landing.is_visible_in_tree())
	# The authored hit reuses the same tile, removes warning and emits the same cave-in.
	assert(_advance_until(game,func(): return game.sim.rubble_depth.get(TARGET,0) == 1))
	assert(not game.world._collapse_warnings.has(WALL) and not landing.is_visible_in_tree())
	assert(game.world._collapse_bursts.any(func(burst): return burst.cell == TARGET))
	assert(hits == [TARGET])
	if DisplayServer.get_name() != "headless":
		assert(game._rumble.stream == game._sound_bank.get_stream("cave_in") and game._rumble.playing)
	# The next pulse must recreate the bracket at the image surface of the new rubble.
	assert(_advance_until(game,func(): return game.sim.collapse_sources[WALL].warning))
	landing = game.world._collapse_warnings[WALL].get_node("RockfallRunout")
	assert(landing.is_visible_in_tree() and landing.global_position.y > 0.1)
	assert(_advance_until(game,func(): return game.sim.rubble_depth.get(TARGET,0) == 2))
	assert(not game.world._collapse_warnings.has(WALL) and hits == [TARGET,TARGET])
	assert(_advance_until(game,func(): return game.sim.collapse_sources[WALL].warning))
	landing = game.world._collapse_warnings[WALL].get_node("RockfallRunout")
	game.sim.reinforced_walls[WALL] = true
	game.sim.advance(0.1)
	game.world.render(game.sim)
	assert(not game.world._collapse_warnings.has(WALL) and not landing.is_visible_in_tree())
	assert(hits == [TARGET,TARGET])
	print("ROCKFALL_RUNOUT_FRONTEND_OK: disclosed actual landing, occupied and fog excluded, no collision, impact cue, repeated pulse, reinforcement")
	quit(0)

func _advance_until(game, check: Callable) -> bool:
	for i in 200:
		game.sim.advance(0.05)
		game._update_fog()
		if check.call():
			game.world.render(game.sim)
			return true
	return false

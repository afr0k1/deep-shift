extends SceneTree
## The actual Ore Some cave must produce the same light list using the native renderer contract.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var rig = game.light_rig
	var version: int = game.world.terrain_revision()
	var current: Array = rig._signatures.duplicate(true)
	assert(not current.is_empty())
	rig.render(game.sim)
	assert(rig._signatures == current)
	rig.render(game.sim,version)
	assert(rig._signatures == current)
	var t0 := Time.get_ticks_usec()
	for i in 180: rig.render(game.sim,version)
	var cached := Time.get_ticks_usec()-t0
	t0 = Time.get_ticks_usec()
	for i in 180: rig.render(game.sim)
	var uncached := Time.get_ticks_usec()-t0
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Vector2i(2,8))
	for i in 65:
		game.sim.advance(.05)
		game._update_fog()
	game.world.render(game.sim)
	assert(game.world.terrain_revision() != version)
	rig.render(game.sim,game.world.terrain_revision())
	var refreshed: Array = rig._signatures.duplicate(true)
	rig.render(game.sim)
	assert(rig._signatures == refreshed)
	print("MINE_LIGHTING_FRONTEND_OK: live Oresome matches default across revealed terrain; 180 cached %d us / uncached %d us (CPU only)" % [cached,uncached])
	quit(0)

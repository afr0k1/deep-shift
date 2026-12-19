extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	var cues: Array[String] = []
	game.sim.excavation_sound.connect(func(cue, _cell): cues.append(cue))
	game.menu.mission_selected.emit("m01")
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Vector2i(4,4))
	assert(not cues.has("dig"), "marking a tile alone must not emit a cut-through")
	# The loose seam needs 6.4 sim seconds of drilling plus approach.
	# Wait for the simulation's actual excavation event, not a guessed duration.
	for step in 480:
		if cues.has("dig"):
			break
		game.sim.advance(0.05)
		if step % 6 == 0:
			game._update_fog()
	assert(cues.count("dig") == 1, "an actual cut-through, not a cursor click or scene load")
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m05")
	var at_start := cues.size()
	_ticks(game,470)
	assert(cues.slice(at_start).count("cave_in") >= 2, "repeat collapses emit actual sound events")
	game.hud.menu_requested.emit()
	game.menu.settings_requested.emit()
	var foley: float = game._sound.volume_db
	var music: float = game._ambient.volume_db
	game.graphics_menu._music_volume.value = 20
	game.graphics_menu._apply.pressed.emit()
	assert(not game._sound_muted and not game._music_muted and game._sound.volume_db == foley)
	assert(game._ambient.volume_db < music)
	game.graphics_menu._music_volume.value = 0
	game.graphics_menu._apply.pressed.emit()
	assert(not game._sound_muted and game._music_muted and not game._ambient.playing)
	game.graphics_menu._music_volume.value = 40
	game.graphics_menu._apply.pressed.emit()
	var independent_music:float=game._ambient.volume_db
	game.graphics_menu._sound_volume.value = 0
	game.graphics_menu._apply.pressed.emit()
	assert(game._sound_muted and game.graphics.snapshot().sound_volume == 0 and game._ambient.volume_db==independent_music)
	assert(not game._ambient.playing and not game._sound.playing and not game._rumble.playing)
	game.queue_free()
	await process_frame
	var resumed := Game.instantiate()
	root.add_child(resumed)
	assert(resumed._sound_muted and resumed.graphics.snapshot().sound_volume == 0)
	resumed.menu.settings_requested.emit()
	assert(resumed.graphics_menu._sound_volume.value == 0)
	assert(resumed.graphics_menu._music_volume.value == 40 and not resumed._music_muted)
	print("NATIVE_AUDIO_FRONTEND_OK: only real dig/rockfall events and restorable volume control")
	quit(0)

func _ticks(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()

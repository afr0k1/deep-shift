extends SceneTree
## Graphical smoke test using only this game's PCM, never microphone input.
const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Audio mix check needs a graphical Godot session.")
		quit(1)
		return
	var effect := AudioEffectCapture.new()
	effect.buffer_length = 3.0
	AudioServer.add_bus_effect(0,effect)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.menu.mission_selected.emit("m01")
	await create_timer(0.7).timeout
	var music := _peak(effect)
	game._apply_graphics({"music_volume":0})
	await create_timer(.18).timeout
	effect.clear_buffer()
	await create_timer(.35).timeout
	var music_off := _peak(effect)
	var score_stopped: bool = not game._ambient.playing
	# Keep AudioServer live but advance mission time deterministically. The
	# recorded effect must come from a real completed cut, not a direct replay.
	game.set_process(false)
	var excavations: Array[Vector2i] = []
	game.sim.excavation_sound.connect(func(cue, cell):
		if cue == "dig":
			excavations.append(cell))
	game.hud.select_mode("dig")
	var target := Vector2i(4,4)
	var center:=Vector3(target.x,.42,target.y)
	game.world.cam.position=center+Vector3(2.0,6.0,3.8)
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
	game.world.tile_pressed.emit(target)
	effect.clear_buffer()
	for step in 480:
		if not excavations.is_empty():
			break
		game.sim.advance(.05)
		if step % 6 == 0:
			game._update_fog()
	if excavations != [target]:
		push_error("Expected one real cut-through at the selected tile.")
		quit(1)
		return
	await create_timer(.48).timeout
	var excavation := _peak(effect)
	game._apply_graphics({"music_volume":75,"sound_volume":0})
	await create_timer(0.15).timeout
	effect.clear_buffer()
	await create_timer(0.3).timeout
	var score_only := _peak(effect)
	var independent:bool=game._ambient.playing and not game._sound.playing and not game._cave_bed.playing
	game._apply_graphics({"music_volume":0})
	await create_timer(.18).timeout
	effect.clear_buffer()
	await create_timer(.3).timeout
	var muted := _peak(effect)
	print("AUDIO_MIX_RESULT music=%f music_off=%f excavation=%f score_only=%f both_muted=%f" % [music,music_off,excavation,score_only,muted])
	var passed := music > .00005 and score_stopped and music_off > .00005 and excavation > music * 3.0 and score_only>.00005 and independent and muted < .00005
	if not passed:
		push_error("Unexpected Godot mix levels.")
	quit(0 if passed else 1)

func _peak(effect: AudioEffectCapture) -> float:
	var frames := effect.get_buffer(effect.get_frames_available())
	var level := 0.0
	for frame in frames:
		level = maxf(level, maxf(absf(frame.x),absf(frame.y)))
	return level

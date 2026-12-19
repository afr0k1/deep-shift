extends SceneTree
## Capture the actual Master bus across the score and two cave-bed wraps.
const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("Use a graphical Godot session with a live audio driver.")
		return
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	await create_timer(.5).timeout
	if game.current_id != "m02" or not game._ambient.playing or not game._cave_bed.playing:
		_fail("Expected the score and cave bed to start in the second mission.")
		return
	# Keep the idle scene and its players; skip the first minute of music only.
	game.set_process(false)
	var score_length: float = game._ambient.stream.get_length()
	game._ambient.seek(score_length - 3.0)
	await create_timer(.5).timeout
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 12.0
	AudioServer.add_bus_effect(0,capture)
	var rate := AudioServer.get_mix_rate()
	var window := roundi(rate * .10)
	var count := 0
	var energy := 0.0
	var min_rms := 1.0
	var max_peak := 0.0
	var max_step := 0.0
	var prior := Vector2.ZERO
	var wrapped := false
	var position: float = game._ambient.get_playback_position()
	var deadline := Time.get_ticks_msec() + 40000
	while count < roundi(rate * 27.25) and Time.get_ticks_msec() < deadline:
		await create_timer(.25).timeout
		var next_position: float = game._ambient.get_playback_position()
		wrapped = wrapped or (position > score_length - 3.0 and next_position < 2.0)
		position = next_position
		var frames := capture.get_buffer(capture.get_frames_available())
		for sample in frames:
			max_peak = maxf(max_peak, maxf(absf(sample.x), absf(sample.y)))
			if count > 0:
				max_step = maxf(max_step, maxf(absf(sample.x - prior.x), absf(sample.y - prior.y)))
			prior = sample
			count += 1
			energy += sample.length_squared() * .5
			if count % window == 0:
				min_rms = minf(min_rms, sqrt(energy / window))
				energy = 0.0
	print("IDLE_MINE_AUDIO_MIX seconds=%.3f peak=%.6f max_step=%.6f min_rms=%.6f dropped=%d score_wrapped=%s" %
		[float(count) / rate, max_peak, max_step, min_rms, capture.get_discarded_frames(), str(wrapped)])
	if count < roundi(rate * 27.25) or not wrapped or capture.get_discarded_frames() != 0:
		_fail("The capture must include the complete wrap window without dropped frames.")
		return
	if max_peak >= .14 or max_step >= .025 or min_rms <= .0004:
		_fail("Unexpected peak, sample jump or near-silent 100 ms window in the idle mix.")
		return
	print("IDLE_MINE_AUDIO_MIX_OK")
	quit(0)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)

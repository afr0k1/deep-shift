extends SceneTree
## Speaks only to the engine's master bus, not any microphone or OS audio.
const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("Graphical Godot is required.")
		return
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 8.0
	AudioServer.add_bus_effect(0,capture)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	if game.current_id != "m02" or not game.world.visible:
		_fail("Campaign menu did not open m02.")
		return
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	game.set_process(false)
	var base: AudioStreamPlayer = game._cave_bed
	var drill: AudioStreamPlayer2D = game._extra_machine_players["drill_hard_loop"]
	if base == null or drill == null:
		_fail("No separate base and drill players.")
		return
	game._sync_mine_foley(.05)
	await create_timer(.2).timeout
	var idle := await _probe(capture,.45)
	if not base.playing or drill.playing or idle < .001:
		_fail("Expected the base alone with music off: %.5f" % idle)
		return
	var target := Vector2i(3,1)
	game.world.focus_cell(target)
	var contact_center:=Vector3(target.x,.42,target.y)
	game.world.cam.position=contact_center+Vector3(2.0,6.0,3.8)
	game.world.cam.look_at(contact_center)
	game.world.refresh_cutaway()
	game.world.render(game.sim)
	await process_frame
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(target)
	if drill.playing:
		_fail("Queued work must not play drilling.")
		return
	var audible_step := false
	for i in 180:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim)
		audible_step = audible_step or game._footsteps.playing
		game._sync_mine_foley(.05)
		if game._drill_level >= .71:
			break
	if not drill.playing or not audible_step:
		_fail("The worker must produce both a walking step and audible rock contact.")
		return
	var drilling := await _probe(capture,.40)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	var gate := Vector2i(13,2)
	game.world.focus_cell(gate)
	var gate_center:=Vector3(gate.x,.42,gate.y)
	game.world.cam.position=gate_center+Vector3(2.0,6.0,3.8)
	game.world.cam.look_at(gate_center)
	game.world.refresh_cutaway()
	game.world.render(game.sim)
	await process_frame
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(gate)
	var full_contact := false
	var heard_release_gap := false
	for i in 760:
		game.sim.advance(.05)
		game._update_fog()
		game._sync_mine_foley(.05)
		full_contact = full_contact or game._drill_level >= .68
		if game.sim.cells.get(gate) == "floor":
			break
		if full_contact and game._drill_level <= .18:
			heard_release_gap = true
	if not heard_release_gap or game.sim.cells.get(gate) != "floor" or game._rumble.stream != game._sound_bank.get_stream("wall_release"):
		_fail("The real gallery gate must ease off the drill and play one distinct stone release.")
		return
	game._apply_graphics({"sound_volume":0})
	await create_timer(.18).timeout
	var muted := await _probe(capture,.25)
	print("M02_MACHINE_MIX_RESULT base=%.5f drilling=%.5f muted=%.5f; distance-driven step and gated release verified" % [idle,drilling,muted])
	if drilling < idle*1.35 or muted > .00005:
		_fail("Drill should lift the bed on contact; zero master should mute both.")
		return
	quit()

func _probe(capture: AudioEffectCapture, window: float) -> float:
	capture.clear_buffer()
	var discarded := capture.get_discarded_frames()
	await create_timer(window).timeout
	if capture.get_discarded_frames() != discarded:
		_fail("The mixer capture dropped data; the reading is not valid.")
		return INF
	var peak := 0.
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	return peak

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)

extends SceneTree
## Actual M09 button/renderer/audio path. Bus taps only the normal four step voices.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
func _initialize()->void: call_deferred("_test")
func _test()->void:
	if DisplayServer.get_name()=="headless": quit(1);return
	var game:=Game.instantiate();root.add_child(game);await process_frame
	root.size=Vector2i(1280,720)
	game.completed=Campaign.PLAYABLE.keys();game.menu.mission_selected.emit("m09");game.set_process(false)
	game._apply_graphics({"sound_volume":85,"music_volume":25})
	var bus:=AudioServer.get_bus_count();AudioServer.add_bus(bus);AudioServer.set_bus_name(bus,"FootfallProbe")
	AudioServer.set_bus_send(bus,game.SFX_BUS)
	for v in game._step_voices: v.bus="FootfallProbe"
	var record:=AudioEffectRecord.new();record.format=AudioStreamWAV.FORMAT_16_BITS
	var capture:=AudioEffectCapture.new();capture.buffer_length=2.
	AudioServer.add_bus_effect(bus,record);AudioServer.add_bus_effect(bus,capture)
	var target:=Vector2i(7,13);game.world.focus_cell(target,6.1,.9)
	for t in 200:
		step(game)
		if game.sim.cells.get(target)=="rubble":break
	assert(game.sim.cells[target]=="rubble")
	var calls:Array=[];var names:Array=[];var firstfall:=false
	game.world.miner_footfall.connect(func(cell,material):
		calls.append(material)
		var matches:=false
		for v in game._step_voices:
			if v.playing and v.stream and v.stream.resource_path.get_file().begins_with("boot_"+str(material)):
				matches=true;names.append(v.stream.resource_path.get_file())
		assert(matches,"A real game voice must select the material's actual PCM source"))
	var out:=OS.get_cmdline_user_args()
	game.hud.select_mode("dig");game.world.miner_pressed.emit(0)
	record.set_recording_active(true);game.world.ground_command.emit(target)
	var peak:=0.;var frost_energy:=0.;var ice_energy:=0.
	# Sim ticks stay fixed; allow the mixer to process normal contacts before
	# advancing across the route. Inspection at the two surfaces is separate.
	for i in 300:
		step(game)
		if i%2==0:
			await process_frame
			for f in capture.get_buffer(capture.get_frames_available()):
				var amp:=maxf(absf(f.x),absf(f.y));peak=maxf(peak,amp)
				if "ice_rubble" in calls:ice_energy+=amp*amp
				elif "frost" in calls:frost_energy+=amp*amp
		if not firstfall and "ice_rubble" in calls:
			firstfall=true
			if not out.is_empty():
				game.hud.render(game.sim);await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out[0]+"/Deep-Shift-v312-M09-ice-footfall.png")
		if game.sim.workers[0].cell==target and game.sim.workers[0].state=="idle":break
	await create_timer(.40).timeout
	for f in capture.get_buffer(capture.get_frames_available()):
		var amp:=maxf(absf(f.x),absf(f.y));peak=maxf(peak,amp);ice_energy+=amp*amp
	record.set_recording_active(false)
	if not out.is_empty():assert(record.get_recording().save_to_wav(out[0]+"/Deep-Shift-v312-M09-step-bus.wav")==OK)
	assert(calls.count("frost")>3 and calls.count("ice_rubble")>0 and names.size()>=calls.size())
	assert(frost_energy>.001 and ice_energy>.001 and peak>.002 and peak<.8)
	print("M09_FROZEN_FOOTFALL_MIX_OK ",calls," sources=",names," peak=",peak," energies=",frost_energy," / ",ice_energy)
	game.free();quit()
func step(game)->void:
	game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.)

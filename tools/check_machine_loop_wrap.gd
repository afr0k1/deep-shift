extends SceneTree
## Actual mixer regression across at least two passes of the long PCM loop.
const Bank := preload("res://game/audio/mine_sound_bank.gd")
const CUES := ["cave_base_loop","drill_contact_loop"]
# Contact was re-authored in v218 with a 0.30 PCM production ceiling.
# The historical .100 bounded an earlier raw recording, not its loop boundary.
const UPPER := [.031,.301]
const LOWER := [.004,.025]

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("Use the native audio test runner.")
		return
	var gains: Array[AudioEffectCapture] = []
	var outputs: Array[AudioStreamPlayer] = []
	var bank := Bank.new()
	for i in CUES.size():
		var bus := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"Loop" + str(i))
		var capture := AudioEffectCapture.new()
		capture.buffer_length = 4.0
		AudioServer.add_bus_effect(bus,capture)
		gains.append(capture)
		var output := AudioStreamPlayer.new()
		root.add_child(output)
		output.bus = AudioServer.get_bus_name(bus)
		output.stream = bank.get_stream(CUES[i])
		outputs.append(output)
	# Validate the actual join separately from the loudest sample anywhere in the file.
	for player in outputs:
		var wav:=player.stream as AudioStreamWAV
		assert(wav != null and not wav.stereo and wav.format==AudioStreamWAV.FORMAT_16_BITS)
		var clip:=wav.data
		var length:=wav.loop_end
		assert(wav.loop_begin==0 and clip.size()==(length+2)*2)
		assert(clip.decode_s16(length*2)==clip.decode_s16(0) and clip.decode_s16(length*2+2)==clip.decode_s16(2))
		var diffs:=PackedInt32Array()
		diffs.resize(length-1)
		for j in range(1,length):diffs[j-1]=absi(clip.decode_s16(2*j)-clip.decode_s16(2*j-2))
		diffs.sort()
		var join:=absi(clip.decode_s16(0)-clip.decode_s16(2*length-2))
		assert(join<=diffs[floori(.99*(diffs.size()-1))],"loop jump exceeds 99th percentile of ordinary differences")
	await process_frame
	for i in CUES.size():
		gains[i].clear_buffer()
		outputs[i].play()
	var totals := [0,0]
	var peaks := [0.0,0.0]
	var until := Time.get_ticks_msec()+32000
	var wanted := roundi(AudioServer.get_mix_rate()*27.25)
	while mini(totals[0],totals[1]) < wanted and Time.get_ticks_msec() < until:
		await create_timer(.30).timeout
		for i in CUES.size():
			var capture := gains[i]
			if capture.get_discarded_frames() != 0:
				_fail("Dropped samples in the loop probe.")
				return
			var block := capture.get_buffer(capture.get_frames_available())
			totals[i] += block.size()
			for sample in block:
				peaks[i] = maxf(peaks[i],maxf(absf(sample.x),absf(sample.y)))
	for i in CUES.size():
		if totals[i] < wanted or peaks[i] >= UPPER[i] or peaks[i] <= LOWER[i]:
			_fail("%s: %d frames, peak %.6f" % [CUES[i],totals[i],peaks[i]])
			return
	print("MACHINE_LOOP_MIX_OK %.5f cave, %.5f drill, %d/%d frames across repeats" % [peaks[0],peaks[1],totals[0],totals[1]])
	for output in outputs:
		output.stop()
		output.queue_free()
	await process_frame
	for i in CUES.size():
		AudioServer.remove_bus(AudioServer.bus_count-1)
	gains.clear()
	quit(0)

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)

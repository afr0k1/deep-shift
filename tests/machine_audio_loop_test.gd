extends SceneTree
const Bank := preload("res://game/audio/mine_sound_bank.gd")
const LOOPS := {"drill_contact_loop":12.0,"drill_hard_loop":5.0,"drill_heavy_loop":5.0,"drill_walker_loop":5.0,"drill_crusher_loop":5.0,
	"engine_light_loop":3.8,"engine_heavy_loop":5.0,"engine_water_loop":2.7,"engine_air_loop":4.5,"cave_base_loop":13.0,
	"base_power_loop":4.0,"base_air_loop":1.3,"base_refinery_loop":4.0,"base_scan_loop":4.0,
	"cavern_water_loop":5.0,"cavern_lava_loop":5.0}

func _initialize() -> void:
	var bank := Bank.new()
	var recording_waves: Array[PackedByteArray] = []
	for key in LOOPS:
		var stream := bank.get_stream(key) as AudioStreamWAV
		assert(stream != null and stream == bank.get_stream(key))
		var pcm := stream.data
		var count := stream.loop_end
		assert(stream.format==AudioStreamWAV.FORMAT_16_BITS and stream.mix_rate==Bank.RATE and not stream.stereo)
		assert(stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_begin == 0)
		assert(count == roundi(float(LOOPS[key])*Bank.RATE))
		assert(pcm.size() == (count+2)*2)
		assert(pcm.decode_s16(count*2) == pcm.decode_s16(0))
		assert(pcm.decode_s16((count+1)*2) == pcm.decode_s16(2))
		if key == "drill_contact_loop":
			# Length alone is insufficient: two copies of the old take also pass.
			var xy:=0.;var xx:=0.;var yy:=0.
			for i in range(Bank.RATE,3*Bank.RATE,4):
				var x:=float(pcm.decode_s16(2*i))
				var y:=float(pcm.decode_s16(2*(i+5*Bank.RATE)))
				xy+=x*y;xx+=x*x;yy+=y*y
			assert(absf(xy)/sqrt(xx*yy)<.25)
		assert(not recording_waves.has(pcm))
		recording_waves.append(pcm)
		var total := 0.0
		var peak := 0.0
		var max_step := 0.0
		var previous := pcm.decode_s16((count-1)*2)/32767.
		var seam := absf(pcm.decode_s16(0)/32767.-previous)
		for i in count:
			var now := pcm.decode_s16(i*2)/32767.
			peak = maxf(absf(now),peak)
			max_step = maxf(max_step,absf(now-previous))
			previous = now
			total += now*now
		var avg := sqrt(total/count)
		if key == "cave_base_loop":
			assert(peak < .044 and avg > .0045 and seam < .006)
		else:
			assert(peak <= .35 and avg > .045 and avg < .14, "recorded sound insufficient or clipping: "+key)
			assert(seam < .035 and seam <= max_step, "bad loop seam: "+key)
		print("%s length=%.1f rms=%.5f peak=%.5f seam=%.5f delta=%.5f" % [key,stream.get_length(), avg,peak,seam,max_step])
	for surface in ["ground","road","rubble"]:
		var clips: Array[PackedByteArray] = []
		for suffix in ["","_1","_2"]:
			var stream := bank.get_stream("boot_"+surface+suffix) as AudioStreamWAV
			assert(stream != null and stream.get_length() > .15 and stream.get_length() < .22 and stream.loop_mode==AudioStreamWAV.LOOP_DISABLED)
			assert(not clips.has(stream.data))
			assert(stream.data.decode_s16(0)==0 and stream.data.decode_s16(stream.data.size()-2)==0)
			clips.append(stream.data)
	print("MACHINE_AUDIO_LOOP_OK: distinct recordings and nine steps, exact continuation samples")
	quit()

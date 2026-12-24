extends SceneTree

const SoundBank = preload("res://game/audio/mine_sound_bank.gd")

func _initialize() -> void:
	var bank := SoundBank.new()
	var other := SoundBank.new()
	var construction_waves: Array[PackedByteArray] = []
	var boots: Array[PackedByteArray] = []
	for key in ["dig","drill","cave_in","tool","mission_complete",
			"construction_ore","construction_stud","construction_crystal","construction_complete","reinforcement_arrive",
			"boot_ground","boot_road","boot_rubble","wall_release","drill_contact_release","drill_hard_release","drill_heavy_release","drill_walker_release","drill_crusher_release","pickup_ore","pickup_crystal","deposit_ore","deposit_crystal","teleport_depart","teleport_vehicle","ui_button","ui_select","ui_order","ui_discovery","shovel_release","rock_warning","defense_warning","monster_roar","rock_monster_step","ice_monster_step","lava_monster_step","monster_crunch","slug_drain","slug_emerge","bat_scare","miner_bite","miner_chew","spider_slip","sonic_pulse","freeze_burst","fence_shock","workshop_lock","fuel_insert","truck_dump","dock_load","dock_unload","recharge_ready","crystal_depleted","mining_pulse_station","mining_pulse_mobile"]:
		var stream := bank.get_stream(key) as AudioStreamWAV
		assert(stream != null and stream == bank.get_stream(key))
		assert(stream.format == AudioStreamWAV.FORMAT_16_BITS and stream.mix_rate == 22050 and not stream.stereo)
		assert(stream.get_length() > (.08 if key.begins_with("ui_") else (.12 if key.begins_with("boot_") else .19)) and stream.get_length() <= 6.001)
		var data := stream.data
		assert(data == (other.get_stream(key) as AudioStreamWAV).data)
		var peak := 0
		var nonzero := 0
		for i in range(0,data.size(),2):
			var sample := data.decode_s16(i)
			peak = maxi(peak,absi(sample))
			if absi(sample)>30: nonzero+=1
		assert(peak > 120 and peak < 26000 and nonzero > 200)
		assert(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED)
		assert(data.decode_s16(0)==0 and data.decode_s16(data.size()-2)==0)
		if key.begins_with("boot_"):
			assert(stream.get_length() <= .21 and peak < 8500 and not boots.has(data))
			boots.append(data)
		if key.begins_with("construction_") or key == "reinforcement_arrive":
			assert(stream.get_length() < (.9 if key == "reinforcement_arrive" else .5))
			assert(peak > 1100 and peak < 8000)
			assert(not construction_waves.has(data))
			# Total high-frequency step energy stays low against the construction
			# thump. Even across many deliveries there's no bright click.
			var power := 0.0
			var diff := 0.0
			var previous := 0.0
			for i in range(0,data.size(),2):
				var sample := float(data.decode_s16(i))
				power += sample*sample
				diff += (sample-previous)*(sample-previous)
				previous = sample
			assert(diff < power * .42)
			construction_waves.append(data)
		print(key," ",stream.get_length(),"s, peak ",peak,"/32767")
	for key in ["shovel_work_loop","wall_hammer_loop","repair_ratchet_loop","dozer_scoop_loop","bat_flight_loop","slug_slide_loop","workshop_hoist_loop","recharge_hum_loop"]:
		var stream:=bank.get_stream(key) as AudioStreamWAV
		assert(stream!=null and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and stream.mix_rate==22050 and not stream.stereo)
		assert(stream.loop_end==stream.data.size()/2-2)
		assert(stream.data.decode_s16(stream.loop_end*2)==stream.data.decode_s16(0))
		assert(stream.data.decode_s16((stream.loop_end+1)*2)==stream.data.decode_s16(2))
	var music := bank.get_stream("cave_music") as AudioStreamOggVorbis
	assert(music != null and music.loop and music.loop_offset == 0.0)
	assert(absf(music.get_length()-128.0) < .02)
	assert(music == bank.get_stream("cave_ambience"))
	print("cave_music ", music.get_length(), "s, seamless loop configured")
	assert(bank.get_stream("missing")==null)
	print("MINE_SOUND_BANK_OK")
	quit()

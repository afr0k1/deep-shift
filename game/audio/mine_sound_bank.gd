extends RefCounted
## Original Foley, licensed field recordings, and the score "A Light Below".
const RATE := 22050
const DURATIONS := {"dig":.32,"drill":.72,"cave_in":1.86,"lava_crust_break":.81,"tool":.21,"mission_complete":1.44,
	"construction_ore":.245,"construction_stud":.226,"construction_crystal":.286,"construction_complete":.458,"reinforcement_arrive":.79,
	"boot_ground":.16,"boot_road":.145,"boot_rubble":.20,"wall_release":.78}
var _bank: Dictionary = {}

func get_stream(key: String) -> AudioStream:
	if key == "cave_music" or key == "cave_ambience":
		return preload("res://game/audio/cavern_suite.ogg")
	if key == "cave_base_loop":
		return _machine_loop(key)
	if key in ["drill_contact_loop","drill_hard_loop","drill_heavy_loop","drill_walker_loop","drill_crusher_loop","drill_walker_release","drill_crusher_release","drill_contact_release","drill_hard_release","drill_heavy_release","engine_light_loop","engine_heavy_loop","engine_walker_loop","engine_crusher_loop","engine_water_loop","engine_air_loop","walker_foot",
		"dig","drill","wall_release","cave_in","pickup_ore","pickup_crystal","deposit_ore","deposit_crystal","store_crystal_seat","truck_load_ore","truck_load_crystal",
		"base_power_loop","base_air_loop","base_refinery_loop","base_scan_loop","cavern_water_loop","cavern_lava_loop",
		"lava_crust_break","construction_ore","construction_stud","construction_barrier","construction_crystal","construction_complete","reinforcement_arrive","teleport_pad_materialize",
		"workshop_hoist_loop","recharge_hum_loop","workshop_lock","fuel_insert","truck_dump","dock_load","dock_unload","recharge_ready","crystal_depleted","mining_pulse_station","mining_pulse_mobile",
		"slug_slide_loop","bat_flight_loop","monster_roar","rock_monster_step","ice_monster_step","lava_monster_step",
		"road_stamp","miner_toss","miner_landing","monster_crunch","slug_drain","slug_emerge","bat_scare","miner_bite","miner_chew","spider_slip","sonic_pulse","freeze_burst","fence_shock",
		"shovel_work_loop","wall_hammer_loop","repair_ratchet_loop","dozer_scoop_loop","dozer_settle","shovel_release","rock_warning","defense_warning",
		"teleport_vehicle","teleport_depart","ui_button","ui_select","ui_order","ui_discovery"] or key.begins_with("boot_"):
		return _field_recording(key)
	return _foley(key)

func _field_recording(key: String) -> AudioStreamWAV:
	if _bank.has(key): return _bank[key]
	var path := "res://game/audio/field/%s.wav" % key
	if not ResourceLoader.exists(path): return null
	var stream := load(path) as AudioStreamWAV
	if stream == null: return null
	if key.ends_with("_loop"):
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size()/2-2
	_bank[key] = stream
	return stream

func _foley(key: String) -> AudioStreamWAV:
	if not DURATIONS.has(key): return null
	if _bank.has(key): return _bank[key]
	var count := roundi(RATE*float(DURATIONS[key]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1687203+str(key).hash()
	var data := PackedByteArray()
	data.resize(count*2)
	var bass := 0.0
	var mids := 0.0
	var low_mids := 0.0
	for i in count:
		var t := float(i)/RATE
		var white := rng.randf_range(-1.,1.)
		bass += (white-bass)*.027
		low_mids += (white-low_mids)*.093
		mids += (white-mids)*.28
		var grit := mids-low_mids
		var s := 0.0
		match key:
			"dig":
				var hit := _thud(t,67.,34.)
				var chip := _chip(t,0.008,1115.,52.)+.42*_chip(t,.068,1476.,53.)+.23*_chip(t,.117,1243.,65.)
				s = hit*.34 + (grit*.83+bass*.62)*_pulse(t,.005,.006,24.) + chip*.10
				s += grit*_pulse(t,.073,.018,22.)*.28
			"drill":
				var motion := _smooth(0.0,.085,t)*(1.0-_smooth(.53,.71,t))
				var load := .62+.23*sin(TAU*23.0*t)+.15*sin(TAU*(44.7*t-8.0*t*t))
				s = motion*((.42*grit+.18*mids+.21*bass)*load + .042*sin(TAU*(100.0*t-16.2*t*t)))
				for j in 7:
					var d := .098+j*.074
					s += (.092*_thud(t-d,93.-j*4.,48.)+.17*grit*_pulse(t,d,.003,64.))*motion
			"cave_in":
				var roll := _smooth(.028,.25,t)*(1.0-_smooth(.71,1.80,t))
				var instability := .67+.20*sin(TAU*4.29*t)+.13*sin(TAU*8.01*t)
				s = (bass*1.03+low_mids*.39)*roll*instability
				for j in 6:
					var d: float = [.025,.117,.225,.347,.595,.772][j]
					var weight: float = [1.,.51,.71,.67,.40,.32][j]
					s += weight*(.26*_thud(t-d,42.+j*3.1,14.+j*2.)+.46*grit*_pulse(t,d,.014,30.))
				var rain := _smooth(.13,.25,t)*(1.0-_smooth(.49,1.56,t))
				s += grit*rain*(.16+.143*pow(maxf(0.,sin(TAU*(19.0*t+1.6*t*t))),4.0))
			"lava_crust_break":
				# An undercut crust hinges down, then a short unpitched gas release.
				# No looping distress tone or synthesized equivalent of a UI alarm.
				s = .45*_thud(t-.015,69.,18.)+.18*_thud(t-.119,48.,18.)
				s += (.34*low_mids+.27*grit)*_pulse(t,.011,.007,31.)
				var vent:=_smooth(.079,.172,t)*(1.-_smooth(.225,.766,t))
				s += (grit*.39+low_mids*.22)*vent*(.70+.30*sin(16.*t+1.6*sin(8.*t)))
			"tool":
				s = .19*_thud(t,116.,43.) + .35*grit*_pulse(t,0.0,.004,77.)
				s += .13*_chip(t,.003,1272.,55.) + .07*_chip(t,.052,1739.,59.)
			"mission_complete":
				s = .13*_mallet(t-.016,261.63) + .13*_mallet(t-.184,329.63)
				s += .14*_mallet(t-.355,392.0) + .11*_mallet(t-.515,523.25)
				s += .06*_mallet(t-.520,329.63) + .046*_mallet(t-.534,392.0)
			"construction_ore":
				# Dull weight and a little grit as the block settles.
				s = .107*_thud(t-.009,58.,28.)
				s += (.34*bass+.19*low_mids)*_pulse(t,.011,.014,33.)
				s += .043*_thud(t-.066,72.,43.)
			"construction_stud":
				# Short steel seating tab with a damped follow-through.
				s = .102*_thud(t-.007,101.,39.)
				s += .14*low_mids*_pulse(t,.006,.007,38.)
				s += .036*_chip(t,.031,259.,62.)+.019*_thud(t-.059,89.,46.)
			"construction_crystal":
				# Hard mineral against a lined socket, not a notification chime.
				s = .087*_thud(t-.011,84.,31.)
				s += .039*_chip(t,.017,296.,36.)+.014*_chip(t,.046,372.,53.)
				s += .10*low_mids*_pulse(t,.012,.014,36.)
			"construction_complete":
				# A double latch and downshift, with the final lock carrying weight.
				s = .072*_thud(t-.014,94.,33.)+.151*_thud(t-.101,56.,23.)
				s += .042*_chip(t,.026,251.,62.)+.044*_chip(t,.116,178.,38.)
				s += (.23*bass+.17*low_mids)*_pulse(t,.109,.021,19.)
			"reinforcement_arrive":
				# A broad rising field decays as the platform takes the load.
				# Keep the moving partials low and the landing softly damped.
				var field := _smooth(.01,.29,t)*(1.0-_smooth(.36,.65,t))
				var phase := TAU*(72.0*t+19.0*t*t)
				s = field*(.073*sin(phase)+.022*sin(phase*1.5+.6)+.19*bass)
				s += .103*_thud(t-.385,59.,25.)
				s += .026*_thud(t-.446,117.,39.)
				s += .13*low_mids*_pulse(t,.388,.022,25.)
			"boot_ground":
				s = .19*_thud(t-.005,112.,46.) + (.39*grit+.18*low_mids)*_pulse(t,.010,.008,38.)
			"boot_road":
				s = .16*_thud(t-.004,128.,48.) + (.24*grit+.11*low_mids)*_pulse(t,.007,.004,53.)
				s += .019*_chip(t,.011,425.,67.)
			"boot_rubble":
				s = .16*_thud(t-.004,94.,47.) + (.44*grit+.24*low_mids)*_pulse(t,.007,.005,35.)
				s += .23*grit*_pulse(t,.049,.004,54.) + .013*_chip(t,.050,580.,74.)
			"wall_release":
				# The face cracks, then loose pieces hit lower down. No UI chime.
				s = (.42*grit+.29*low_mids)*_pulse(t,.015,.006,48.)
				s += .32*_thud(t-.089,53.,23.) + (.42*bass + .21*low_mids)*_pulse(t,.084,.013,11.)
				for j in 5:
					var d := .12 + .059*j + .008*(j%2)
					var weight := 1.0-float(j)*.12
					s += weight*(.096*_thud(t-d,70.+j*7.,43.)+.20*grit*_pulse(t,d,.004,36.))
		s *= _smooth(0.0,.0036,t)*(1.0-_smooth(float(DURATIONS[key])-.043,float(DURATIONS[key])-.001,t))
		# Soft ceiling catches overlapping Foley transients without brick-wall clipping.
		s *= .81/(1.0+absf(s)*.59)
		data.encode_s16(i*2,roundi(clampf(s,-.88,.88)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	_bank[key] = stream
	return stream

func _machine_loop(key: String) -> AudioStreamWAV:
	if _bank.has(key): return _bank[key]
	var drilling := key == "drill_contact_loop"
	var seconds := 5 if drilling else 13
	var count := seconds * RATE
	var rng := RandomNumberGenerator.new()
	rng.seed = 304019 if drilling else 451299
	# All oscillators complete an integer number of turns by loop-end.
	# Joined, phase-dispersed partials avoid any identifiable onset or repeat tick.
	var modes := PackedVector3Array()
	for i in (27 if drilling else 19):
		var frequency := rng.randf_range(79.,645.) if drilling else rng.randf_range(43.,320.)
		var gain := rng.randf_range(.0016,.0048) if drilling else rng.randf_range(.0004,.0016)
		modes.append(Vector3(roundf(frequency*seconds),rng.randf_range(0.,TAU),gain))
	var data := PackedByteArray()
	# Godot's PCM resampler can read through the forward-loop endpoint.
	# Guard samples continue the waveform without changing the loop period.
	data.resize((count+2)*2)
	for i in count:
		var theta := TAU*float(i)/count
		var rough := 0.0
		for mode in modes:
			rough += sin(theta*mode.x+mode.y)*mode.z
		var sample: float
		if drilling:
			var pressure := .84+.09*sin(theta*7.+.3)+.07*sin(theta*11.)
			var motor := 284.*theta+.15*sin(theta*18.)+.31*cos(theta*3.)
			var teeth := .69+.16*sin(theta*119.)+.15*sin(theta*163.+1.2)
			sample = pressure*(.029*sin(motor)+.009*sin(motor*2.+.7)+rough*teeth*1.6)
		else:
			var air := .78+.10*sin(theta+.2)+.08*cos(3.*theta+.6)
			var fan := 777.*theta+.3*sin(7.*theta)
			sample = air*(rough+.009*sin(fan)+.004*sin(fan*1.5+theta*.5)+.0035*sin(theta*1084.+.91))
		data.encode_s16(i*2,roundi(clampf(sample,-.18,.18)*32767.))
	data.encode_s16(count*2,data.decode_s16(0))
	data.encode_s16((count+1)*2,data.decode_s16(2))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	_bank[key] = stream
	return stream

func _smooth(low: float, high: float, t: float) -> float:
	var a := clampf((t-low)/(high-low),0.0,1.0)
	return a*a*(3.0-2.0*a)

func _pulse(t: float, start: float, attack: float, decay: float) -> float:
	var d := t-start
	if d<=0.0: return 0.0
	return _smooth(0.0,attack,d)*exp(-d*decay)

func _thud(t: float, f: float, falloff: float) -> float:
	if t<0.0: return 0.0
	var ph := TAU*(f*t + .43*(1.0-exp(-t*48.0)))
	return (sin(ph)+.25*sin(ph*1.78))*_pulse(t,0.0,.004,falloff)

func _chip(t: float, start: float, f: float, damping: float) -> float:
	var d := t-start
	if d<0.: return 0.
	return (sin(TAU*d*f)+.32*sin(TAU*d*f*1.459)+.16*sin(TAU*d*f*2.35))*_pulse(d,0.,.002,damping)

func _mallet(t: float, pitch: float) -> float:
	if t<0.0: return 0.
	var ph := TAU*t*pitch
	return _pulse(t,0.,.012,6.7)*(sin(ph)+.32*exp(-5.3*t)*sin(ph*2.0)+.17*exp(-17.0*t)*sin(ph*2.76))

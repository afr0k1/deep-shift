extends "support/screen_player.gd"
const CUE="engine_air_loop"
var driver:=-1
var cap:=AudioEffectCapture.new()
var monitor:int
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(Campaign.entry("m12",g.completed).unlocked);await launch_row(11)
	assert(g.current_id=="m12" and g.sim.crystals==4 and not g.sim.finished)
	g.set_process(false);g._process(0.)
	cell(Vector2i(2,8),KEY_3);cell(Vector2i(2,7),KEY_5);cell(Vector2i(2,9),KEY_4)
	cell(Vector2i(2,7),KEY_1);g._process(0.);await process_frame
	var train=g.hud._transport_action;assert(train.is_visible_in_tree() and not train.disabled)
	input_click(train.get_global_rect().get_center());clock_until("trained driver",func():return g.sim.workers.any(func(w):return w.get("driver",false)),30.)
	key(KEY_1);var vehicles:Button=g.hud._page_buttons.vehicles
	assert(vehicles.is_visible_in_tree());input_click(vehicles.get_global_rect().get_center());var purchase:Button=g.hud._tools["vehicle_scout"][0]
	assert(purchase.is_visible_in_tree());input_click(purchase.get_global_rect().get_center())
	assert(g.mode=="vehicle_scout");input_click(screen_cell(Vector2i(2,9)))
	clock_until("scout landed",func():return g.sim.workers.any(func(w):return w.vehicle=="hover_scout"),45.)
	for gate in [Vector2i(10,4),Vector2i(11,4)]:
		cell(gate,KEY_1);clock_until("dry crossing",func():return g.sim.cells[gate] in ["floor","rubble"],45.)
	driver=g.sim.workers.find_custom(func(w):return w.vehicle=="hover_scout")
	assert(driver>=0);assert(select_rig())
	var from:Vector2=g.sim.workers[driver].pos
	right(Vector2i(10,8))
	assert(g.sim.workers[driver].state!="direct_move" and g.sim.workers[driver].pos==from)
	AudioServer.add_bus();monitor=AudioServer.get_bus_count()-1
	AudioServer.set_bus_name(monitor,"M12 native scout monitor");AudioServer.set_bus_send(monitor,g.MACHINE_BUS)
	cap.buffer_length=8.;AudioServer.add_bus_effect(monitor,cap)
	for slot in g._engine_loop_slots[CUE]:slot.voice.bus="M12 native scout monitor"
	var idle:float=await probe();assert(idle<.00005)
	var dest:=Vector2i(15,9)
	right(dest);assert(g.sim.workers[driver].state=="direct_move")
	var sounding:=0;var ticks:=0;var max_delta:=0.;var min_delta:=10.;var elapsed:=0.
	var baseline:bool=not args.is_empty() and args[0].begins_with("--baseline")
	var fast:bool="--fast" in args
	var smooth:bool="--smooth" in args
	var dt:=1./30. if smooth else .10 if fast else .20
	if fast:
		var faster:Button=g.hud._flight_buttons[5]
		while g.speed<2.0:input_click(faster.get_global_rect().get_center())
	var updates:=48 if smooth else 10
	var rolling:=PackedVector2Array()
	cap.clear_buffer()
	for n in updates:
		var old:Vector2=g.sim.workers[driver].pos
		g._process(dt);elapsed+=dt
		var d:float=g.sim.workers[driver].pos.distance_to(old)
		max_delta=maxf(max_delta,d);min_delta=minf(min_delta,d)
		if d>(.03 if smooth else .55):
			ticks+=1
			if g._engine_loop_slots[CUE].any(func(s):return s.worker==driver and s.voice.playing):sounding+=1
		await create_timer(dt).timeout
		rolling.append_array(cap.get_buffer(cap.get_frames_available()))
	var rms:=0.
	for v in rolling:rms+=v.length_squared()
	assert(rolling.size()>5000)
	rms=sqrt(rms/(2.*rolling.size()))
	print("M12_SCOUT_ROLLING_CAPTURE frames=",rolling.size()," RMS=",rms," speed=",g.speed," dt=",dt)
	if captures and not baseline:
		var wav:=AudioStreamWAV.new();wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.stereo=true;wav.mix_rate=int(AudioServer.get_mix_rate())
		var bytes:=PackedByteArray();bytes.resize(rolling.size()*4)
		for j in rolling.size():
			bytes.encode_s16(j*4,roundi(clampf(rolling[j].x,-1.,1.)*32767.))
			bytes.encode_s16(j*4+2,roundi(clampf(rolling[j].y,-1.,1.)*32767.))
		wav.data=bytes
		assert(wav.save_to_wav(args[-1]+"/m12-scout-native.wav")==OK)
	var moving:float=await probe()
	print("M12_SCOUT_PCM moving_slow ",moving," idle ",idle," frames_gt_055 ",ticks," voiced ",sounding," travel range ",min_delta,"..",max_delta)
	assert(ticks>=7)
	if baseline:
		assert(sounding==0 and moving<.00005 and rms<.00005);print("M12_SCOUT_DROPOUT_REPRODUCED");quit();return
	assert(sounding==ticks and moving>.0005 and rms>.0005)
	await shot("m12-moving-scout")
	if captures:
		key(KEY_F2);g._process(0.);await shot("m12-scout-shoulder");key(KEY_F1);g._process(0.)
	key(KEY_ESCAPE);assert(g.pause_menu.visible);g._process(.20)
	var paused:float=await probe();assert(paused<.00005)
	key(KEY_ESCAPE);assert(not g.pause_menu.visible)
	clock_until("arrived on dry far shore",func():return g.sim.workers[driver].cell==dest and g.sim.workers[driver].state=="idle",35.)
	for n in 12:g._process(.05)
	assert(await probe()<.00005)
	var park:Button=g.hud._parking_action;assert(park.is_visible_in_tree() and not park.disabled)
	input_click(park.get_global_rect().get_center())
	assert(g.sim.parked_vehicles[dest].kind=="hover_scout")
	key(KEY_F5);key(KEY_ESCAPE);await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
	assert(g.current_id=="m12" and g.sim.parked_vehicles[dest].kind=="hover_scout")
	g.set_process(false);g._process(.2);assert(await probe()<.00005)
	await shot("m12-parked")
	for gate in [Vector2i(18,4)]:
		cell(gate,KEY_1);clock_until("east opened",func():return g.sim.cells[gate] in ["floor","rubble"],45.)
	for wave in 140:
		if g.sim.finished or g.sim.failed:break
		for c in g.sim.revealed:
			if g.sim.queued.size()>=10:break
			if g.sim.cells[c]=="crystal" and not g.sim.queued.has(c) and g.sim._route(g.sim.base,c,true)!=null:
				var p:=screen_cell(c)
				if p.is_finite():key(KEY_1);input_click(p)
		for n in 75:
			if not g.sim.finished:g._process(1./30.)
	assert(g.sim.finished and not g.sim.failed and g.sim.crystals==20)
	print("M12_SCOUT_ROUTE_COMPLETE stored=",g.sim.crystals," delivered=",g.sim.delivered_crystals," air=",g.sim.oxygen_remaining," parked=",dest," paused PCM=",paused)
	await shot("m12-victory");quit()

func select_rig()->bool:
	key(KEY_1)
	var pos:Vector3=g.world.fleets[driver].global_position
	for attempt in 12:
		for y in [.34,.52,.7,1.,.1]:
			for x in [0.,.20,-.20]:
				var p:Vector2=g.world.cam.unproject_position(pos+Vector3(x,y,0.))
				var tile=g.world._pick(p)
				if g.world._pick_vehicle(p,g.world._pick_distance_sq,tile)==driver:
					input_click(p)
					if g._selected_vehicle==driver:return true
		key(KEY_Q);g.world.render(g.sim,0.)
	return false
func right(c:Vector2i):
	var p:=screen_cell(c);assert(p.is_finite(),str(c))
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=pressed;root.push_input(e,true)
func probe()->float:
	await create_timer(.24).timeout;cap.clear_buffer();await create_timer(.23).timeout
	var f:=cap.get_buffer(cap.get_frames_available());var power:=0.
	assert(f.size()>1000)
	for v in f:power+=v.length_squared()
	return sqrt(power/(2.*f.size()))

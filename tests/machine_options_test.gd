extends "support/screen_player.gd"
var cap=AudioEffectCapture.new()
var monitor_foot=AudioEffectCapture.new()
var monitor_music=AudioEffectCapture.new()
var hz:int
var armed:=false
func capture(node:AudioEffectCapture)->float:
	var buf=node.get_buffer(node.get_frames_available())
	var power:=0.
	for value in buf:power+=value.length_squared()
	return sqrt(power/maxf(1,2*buf.size()))
func start_tap(title:String,dest:String,probe:AudioEffectCapture,at:int=-1)->int:
	AudioServer.add_bus(at)
	var index=at if at>=0 else AudioServer.bus_count-1
	AudioServer.set_bus_name(index,title);AudioServer.set_bus_send(index,dest)
	probe.buffer_length=12.;AudioServer.add_bus_effect(index,probe);return index
func setting(value:bool,which:String="machine"):
	key(KEY_F10);await process_frame
	var ui=g.graphics_menu
	await shot("panel-open-"+str(root.size.x));print("PANEL ",ui.visible," ",ui._frame.get_global_rect()," ",ui._back.get_global_rect()," ",root.size)
	assert(ui.visible and ui._back.get_global_rect().end.y<=root.size.y and ui._frame.get_global_rect().position.y>=0)
	var slider:HSlider=ui._machine_volume if which=="machine" else ui._sound_volume
	var rect=slider.get_global_rect();input_click(Vector2(rect.end.x-1 if value else rect.position.x+1,rect.get_center().y))
	assert(slider.value==(100 if value else 0))
	input_click(ui._apply.get_global_rect().get_center());await process_frame
	assert(g.graphics.snapshot().get(which+"_volume")==slider.value)
	var cfg=ConfigFile.new();assert(cfg.load("user://graphics.cfg")==OK and cfg.get_value("graphics",which+"_volume")==slider.value)
	await shot("mix-"+which+("-100" if value else "-0")+"-"+str(root.size.x))
	input_click(ui._back.get_global_rect().get_center());await process_frame
	assert(not ui.visible)
func go():
	root.size=Vector2i(800,480);captures=true
	var args=OS.get_cmdline_user_args()
	var scout:bool=args[0].contains("scout")
	if scout:captures=false
	g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(11 if scout else 0)
	g.set_process(false);g._process(0.)
	var fx=AudioServer.get_bus_index(g.SFX_BUS)
	assert(AudioServer.get_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS))==g.SFX_BUS)
	assert(g.graphics.snapshot().machine_volume==100)
	start_tap("Verified machine output",g.SFX_BUS,cap,fx+1)
	AudioServer.set_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS),"Verified machine output")
	start_tap("Verified boot output",g.SFX_BUS,monitor_foot)
	for v in g._step_voices:assert(v.bus==g.SFX_BUS);v.bus="Verified boot output"
	start_tap("Verified score output","Master",monitor_music)
	g._ambient.bus="Verified score output"
	for dict in [g._engine_loop_slots,g._drill_loop_slots]:
		for cue in dict:
			for s in dict[cue]:assert(s.voice.bus==g.MACHINE_BUS)
	for v in g._drill_release_voices:assert(v.bus==g.MACHINE_BUS)
	assert(g._rumble.bus==g.SFX_BUS and g._rock_warning.bus==g.SFX_BUS and g._ui_audio.bus==g.SFX_BUS)
	if scout:await scout_case();return
	cell(Vector2i(4,4),KEY_1)
	clock_until("active drill",func():return g._drill_contact.playing,35.)
	await samples(1.0);var loud=capture(cap);assert(loud>.0002)
	var music_before:float=g._ambient.volume_db
	await setting(false)
	g._process(.03);await samples(1.0)
	var silent=capture(cap);var score=capture(monitor_music)
	assert(silent==0 and score>.00001 and g._ambient.volume_db==music_before)
	await setting(true);g._process(.03);await samples(1.);assert(capture(cap)>.0002)
	root.size=Vector2i(1280,720);await process_frame;await setting(false)
	await samples(.3);assert(capture(cap)==0)
	clock_until("gallery breach",func():return g.sim.revealed.has(g.sim.base),80.)
	cell(Vector2i(4,7),KEY_1)
	var foot_energy:=0.
	for i in 180:
		g._process(.1)
		await create_timer(.02).timeout
		foot_energy=maxf(foot_energy,capture(monitor_foot))
		if foot_energy>.0001:break
	var residue=capture(cap);print("ISOLATION boot=",foot_energy," machine=",residue," music=",score);assert(foot_energy>.0001 and residue==0)
	await setting(false,"sound");assert(AudioServer.is_bus_mute(fx));await setting(true,"sound")
	await setting(true);print("M01_MIX_OK drill=",loud," muted=",silent," music=",score," boot=",foot_energy);quit()
func samples(seconds:float):
	await create_timer(.3).timeout
	for e in [cap,monitor_music,monitor_foot]:e.clear_buffer()
	await create_timer(seconds).timeout
var driver:=-1
func scout_case():
	root.size=Vector2i(1280,720);await process_frame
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
	right(Vector2i(15,9));g._process(.20);await samples(.7)
	var active=capture(cap);assert(active>.0002)
	await setting(false)
	g._process(.2);await samples(.7);var off=capture(cap);assert(off==0)
	key(KEY_ESCAPE);g._process(.2);await samples(.4);assert(capture(cap)==0);key(KEY_ESCAPE)
	await setting(true)
	for i in 4:g._process(.14)
	await samples(.7);var restored=capture(cap);print("RESTORED ",restored," pause=",g.paused," pos=",g.sim.workers[driver].pos," state=",g.sim.workers[driver].state);assert(restored>.0002)
	clock_until("landed far shore",func():return g.sim.workers[driver].cell==Vector2i(15,9) and g.sim.workers[driver].state=="idle",35.)
	for i in 12:g._process(.05)
	await samples(.6);assert(capture(cap)==0)
	print("M12_MIX_OK active=",active," muted=",off," restored=",restored," idle=0");quit()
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


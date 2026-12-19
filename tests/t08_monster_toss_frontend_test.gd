extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var g
var tosses:Array=[]
var landings:Array=[]
var mixer:AudioEffectCapture
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t08");g.set_process(false)
	g.world.miner_toss_landed.connect(func(c):landings.append(c))
	g.sim.rock_miner_tossed.connect(func(m,w,origin,landing):tosses.append([m,w,origin,landing]))
	act("road",Vector2i(4,7));act("power_station",Vector2i(4,6));act("energy_fence",Vector2i(5,7))
	assert(g.sim.structures[Vector2i(5,7)].powered)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0)
	for x in range(4,12):
		g.world.ground_command.emit(Vector2i(x,7))
		assert(until(func():return g.sim.workers[0].cell==Vector2i(x,7),7.))
	g.world.ground_command.emit(Vector2i(10,7))
	assert(until(func():return g.sim.workers[0].cell==Vector2i(10,7),6.))
	assert(until(func():return g.sim.monsters[0].pos.x<11.9,25.))
	assert(tosses.is_empty())
	var ore:int=g.sim.ore
	var crystals:int=g.sim.crystals
	aim(Vector2(11,7))
	g.world.ground_command.emit(Vector2i(12,7))
	assert(until(func():return not tosses.is_empty(),3.))
	assert(tosses.size()==1 and landings.is_empty())
	assert(g._sound_bank.get_stream("miner_toss")!=null and g._sound_bank.get_stream("miner_landing")!=null)
	assert_voice("miner_toss")
	var e:Array=tosses[0]
	var landing:Vector2i=e[3]
	assert(e[0]==0 and e[1]==0 and g.sim.workers[0].cell==landing and g.sim.workers[0].pos==Vector2(landing))
	assert(g.sim.workers[0].stun>.90 and g.sim.workers[0].state=="idle" and g.sim.workers[0].path.is_empty())
	assert(g.sim.cells[landing]=="floor" and (not g.sim.fog_enabled or g.sim.revealed.has(landing)) and g.sim.ore==ore and g.sim.crystals==crystals)
	var held:Vector2=g.sim.monsters[0].pos
	g.sim.advance(.31);g._update_fog();render()
	var suit:Node3D=g.world.miners[0].get_node("Suit")
	assert(g.sim.monsters[0].pos==held and g.sim.monsters[0].toss_recovery>0.)
	assert(suit.position.y>.22 and suit.rotation.x<-.2)
	var airborne:=suit.transform
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(suit.transform.is_equal_approx(airborne) and tosses.size()==1 and landings.is_empty())
	g._close_pause_menu()
	g.hud.save_requested.emit();assert(Save.read_slot().state.workers[0].stun>0.)
	if DisplayServer.get_name()!="headless":
		mixer=AudioEffectCapture.new()
		mixer.buffer_length=1.
		AudioServer.add_bus_effect(AudioServer.get_bus_index(g.SFX_BUS),mixer)
		mixer.clear_buffer()
	g.sim.advance(.35);g._update_fog();aim(Vector2(landing));render()
	assert(landings==[landing])
	assert_voice("miner_landing")
	if mixer!=null:
		await create_timer(.34,true,false,true).timeout
		var samples:=mixer.get_buffer(mixer.get_frames_available())
		var peak:=0.
		var sum_squares:=0.
		for frame in samples:
			peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
			sum_squares+=frame.length_squared()
		assert(samples.size()>500 and peak>.001 and peak<.70 and mixer.get_discarded_frames()==0)
		print("T08_LANDING_SFX native mix peak=%.5f RMS=%.5f"%[peak,sqrt(sum_squares/(2.*samples.size()))])

	var fx:Node3D=g.world._rock_miner_tosses[0].landing_fx
	assert(fx.visible and fx.position.is_equal_approx(Vector3(landing.x,.035,landing.y)))
	var chip:Transform3D=fx.get_node("Chip0").transform
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(landings==[landing] and fx.get_node("Chip0").transform.is_equal_approx(chip))
	g._close_pause_menu()
	await capture(Vector2(landing))

	assert(until(func():return g.sim.workers[0].stun<=0.,2.))
	render()
	assert(absf(suit.position.x)<.001 and absf(suit.position.z)<.001 and g.world._rock_miner_tosses.is_empty())
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	render()
	assert(g.world._rock_miner_tosses.is_empty() and g.sim.workers[0].cell==landing and g.sim.monsters[0].pos==held and g.sim.monsters[0].toss_recovery>0.)
	assert(until(func():return g.sim.workers[0].stun<=0.,2.))
	assert(g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==landing and tosses.size()==1 and landings==[landing])
	assert(until(func():return g.sim.finished,30.) and g.sim.monsters_repelled==1)
	print("T08_MONSTER_TOSS_OK actual contact, two positional cues, landing particles, pause, saved recovery, fence victory")
	quit()
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func render():g.world.render(g.sim,.05);g.hud.render(g.sim)
func assert_voice(cue:String):
	if DisplayServer.get_name()=="headless":return
	assert(g._creature_voices.any(func(v):return v.playing and v.stream!=null and v.stream.resource_path.ends_with("/"+cue+".wav")))

func aim(at:Vector2):
	var center:=Vector3(at.x,.5,at.y)
	g.world.cam.position=center+Vector3(-3.1,4.0,.13)
	g.world.cam.look_at(center)

func capture(at:Vector2):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	aim(at);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1])==OK)

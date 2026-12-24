extends SceneTree
# Standard main scene and existing HUD actions; no scripted changes to stock, timers, workers or terrain.
const Game=preload("res://game/main.tscn")
const SITE=Vector2i(1,3)
const ROAD=Vector2i(1,4)
var game:Node
var cues:Array=[]
func _initialize()->void:call_deferred("_test")
func order(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func frame()->void:
	game.sim.advance(1./30.)
	game._update_fog()
	game.world.render(game.sim,1./30.)
	game.construction.render(game.sim)
func image_file(path:String)->void:
	game._sync_structure_inspection()
	game.hud.render(game.sim)
	game.light_rig.render(game.sim,game.world.terrain_revision())
	game.loose_resources.render(game.sim)
	var center:=Vector3(SITE.x,.38,SITE.y)
	game.world.cam.position=center+Vector3(1.7,2.1,2.3)
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(path)==OK)
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=["m01"];game.menu.mission_selected.emit("m02")
	game.sim.construction_audio_event.connect(func(cue,cell):
		if cell==SITE:cues.append(cue))
	order("upgrade",game.sim.base);order("road",ROAD)
	for i in 1300:
		if game.sim.roads.get(ROAD,false):break
		game.sim.advance(1./30.)
	assert(game.sim.roads.get(ROAD,false))
	order("teleport_pad",SITE)
	var toggle:Button=game.hud._barrier_priority_button
	toggle.pressed.emit()
	assert(game._path_to_power_hint().contains("Включите «Ограды»") and game._path_to_power_hint().contains("0/2"))
	toggle.pressed.emit()
	var loaded:=false
	for i in 1300:
		frame()
		if not game.construction._prior_hands.values().any(func(v):return v[1]=="barrier"):continue
		game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
		assert(game.sim.construction_sites[SITE].barriers_placed==0 and cues.is_empty())
		loaded=true;break
	assert(loaded,"must resume a live rail delivery")
	var capture:AudioEffectCapture
	var check_audio:=DisplayServer.get_name()!="headless"
	if check_audio:
		var center:=Vector3(SITE.x,.25,SITE.y)
		game.world.cam.position=center+Vector3(1.7,2.1,2.3)
		game.world.cam.look_at(center)
		await process_frame
		game._apply_graphics({"music_volume":0,"sound_volume":75})
		var bus:=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"QA rail monitor")
		AudioServer.set_bus_send(bus,"Mine SFX")
		capture=AudioEffectCapture.new();capture.buffer_length=3.
		AudioServer.add_bus_effect(bus,capture)
		for voice in game._construction_voices:voice.bus="QA rail monitor"
	var grips:Array=[]
	var first:Node3D
	for i in 35:
		frame()
		if game.sim.construction_sites[SITE].barriers_placed==1:
			first=game.construction._nodes[SITE].get_node("BarrierLeft")
			assert(grips.any(func(t):return first.global_transform.is_equal_approx(t)),"rail starts where the miner last held it")
			break
		grips.clear()
		for pose in game.construction._prior_hands.values():
			if pose[1]=="barrier":grips.append(pose[2])
	assert(first!=null and cues.count("construction_barrier")==1)
	if check_audio:
		var stream:AudioStreamWAV=game._sound_bank.get_stream("construction_barrier")
		assert(stream!=null and stream.loop_mode==AudioStreamWAV.LOOP_DISABLED)
		assert(game._construction_voices.filter(func(v):return v.playing and v.stream==stream).size()==1)
		capture.clear_buffer()
		await create_timer(.76).timeout
		var samples:=capture.get_buffer(capture.get_frames_available())
		var peak:=0.;var used:=0
		for sample in samples:
			var magnitude:=maxf(absf(sample.x),absf(sample.y));peak=maxf(peak,magnitude)
			if magnitude>.00004:used+=1
		print("BARRIER_AUDIO_NATIVE frames=",samples.size()," audible=",used," peak=",peak)
		assert(peak>.0004 and peak<.35 and used>100,"real construction voice produces bounded non-silent audio")
	var start:=first.global_position
	var finish:Vector3=(first.get_parent().global_transform*first.get_meta("placed_transform")).origin
	assert(start.distance_to(finish)>.1)
	for i in 4:frame()
	assert(first.global_position.distance_to(finish)<start.distance_to(finish) and first.global_position.distance_to(finish)>.01)
	var midway:=first.global_transform
	game.construction.render(game.sim)
	assert(first.global_transform.is_equal_approx(midway),"pause freezes placement")
	var second:=false
	for i in 900:
		frame()
		if game.sim.construction_sites[SITE].barriers_placed==2 and game.sim.construction_sites[SITE].delivered==0:
			second=true
			for j in 20:frame()
			break
	assert(second and cues.count("construction_barrier")==2)
	var scene:Node3D=game.construction._nodes[SITE]
	first=scene.get_node("BarrierLeft")
	var other:Node3D=scene.get_node("BarrierRight")
	assert(absf(first.basis.z.dot(other.basis.z))<.001,"installed rails outline adjacent, not opposite sides of the foundation")
	assert(first.transform.is_equal_approx(first.get_meta("placed_transform")))
	assert(game._path_to_power_hint().contains("груз"))
	var args=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		await image_file(args[-1])
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(cues.count("construction_barrier")==2,"load must not replay locks")
	for i in 2700:
		if game.sim.structures.has(SITE):break
		game.sim.advance(1./30.)
	assert(game.sim.structures.has(SITE) and cues.count("construction_barrier")==2)
	print("BARRIER_HANDOFF_OK M02 paid route; hold/save/resume, hand to ground, pause, two perpendicular rails, 2 cues, build finished")
	quit()


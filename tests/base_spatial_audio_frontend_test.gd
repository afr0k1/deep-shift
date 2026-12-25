extends "res://tests/full_power_activity_frontend_test.gd"
const POWER_CUE:="base_power_loop"
const AIR_CUE:="base_air_loop"
const AIR_A:=Vector2i(3,7)
const AIR_B:=Vector2i(4,8)
func audible(cue:String)->Array:
	return g._base_loop_slots[cue].filter(func(slot):return slot.voice.playing and slot.level>.001)
func verify_mix(cue:String,sites:Array):
	for n in 6:g._sync_environment_voices(.25)
	var rec:Dictionary=g._environment_audio.sample(g.sim,g.world.cam).get(cue,{})
	var voices:=audible(cue)
	assert(voices.size()==sites.size(),str([cue,rec,voices,sites]))
	if sites.is_empty():assert(rec.is_empty() and g._machine_levels.get(cue,0.)<=.001);return
	assert(rec.sites.keys().size()==sites.size())
	var sum:=0.
	for slot in voices:
		assert(sites.has(slot.site) and slot.voice.stream==g._sound_bank.get_stream(cue) and slot.voice.bus==g.SFX_BUS)
		var exact:Vector2=g.world.cam.unproject_position(Vector3(slot.site.x,.42,slot.site.y))
		assert(slot.voice.position.distance_to(exact)<.01)
		sum+=slot.level
	assert(absf(sum-float(rec.level))<.001 and absf(g._machine_levels[cue]-sum)<.001)
	if voices.size()==2:assert(voices[0].voice.position.distance_to(voices[1].voice.position)>45.)
func center_base():
	g.world.focus_cell(Vector2i(3,8),8.0);g.world.render(g.sim,0.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	center_base()
	if "battery" in args:
		assert(g.current_id=="m16" and not g.sim.structures[PLANT16].powered)
		verify_mix(POWER_CUE,[])
		act("dig",PLANT16);g._process(0.);await process_frame
		assert(g.hud._energy_action.visible and not g.hud._energy_action.disabled)
		input_click(g.hud._energy_action.get_global_rect().get_center());await process_frame
		verify_mix(POWER_CUE,[])
		clock_until("actual replacement crystal lights full plant",func():return g.sim.structures[PLANT16].powered,20.)
		verify_mix(POWER_CUE,[PLANT16])
		clock_until("natural energy depletion",func():return not g.sim.structures[PLANT16].powered,30.)
		verify_mix(POWER_CUE,[])
		print("BASE_SPATIAL_BATTERY_OK physically fuelled station produces one existing voice only when powered")
		g._stop_work_audio();await create_timer(.2).timeout;g.queue_free();await process_frame;await process_frame;quit();return
	assert(g.current_id=="m24" and g.sim.structures[A].powered and g.sim.structures[B].powered)
	var rec:Dictionary=g._environment_audio.sample(g.sim,g.world.cam)[POWER_CUE]
	var points:=[g.world.cam.unproject_position(Vector3(A.x,.42,A.y)),g.world.cam.unproject_position(Vector3(B.x,.42,B.y))]
	if "baseline" in args:
		g._sync_environment_voices(.25)
		var p:Vector2=g._extra_machine_players[POWER_CUE].position
		assert(p.distance_to(rec.position)<.01 and p.distance_to(points[0])>20. and p.distance_to(points[1])>20.)
		print("BASE_SPATIAL_OLD_CENTROID actual sites=",points," single source=",p," aggregate=",rec.level)
		g._stop_work_audio();await create_timer(.2).timeout;g.queue_free();await process_frame;await process_frame;quit();return
	if "read" in args:
		assert(g.sim.structures[AIR_A].powered and not g.sim.structures[AIR_B].powered)
		assert(audible(POWER_CUE).is_empty() and audible(AIR_CUE).is_empty())
		verify_mix(POWER_CUE,[A,B]);verify_mix(AIR_CUE,[AIR_A])
		await toggle(AIR_B);center_base();verify_mix(AIR_CUE,[AIR_A,AIR_B])
		print("BASE_SPATIAL_COLD_OK no phantom voices on loading; actual powered second consumer restarts separately")
		g._stop_work_audio();await create_timer(.2).timeout;g.queue_free();await process_frame;await process_frame;quit();return
	verify_mix(POWER_CUE,[A,B]);print("BASE_SPATIAL_DUAL_ACTUAL sites=",audible(POWER_CUE).map(func(slot):return [slot.site,slot.voice.position])," aggregate=",g._machine_levels[POWER_CUE]," unchanged old centroid=",rec.position)
	for i in g.sim.workers.size():
		if g.sim.workers[i].cell in [AIR_A,AIR_B]:move_to(i,Vector2i(1,6))
	for c in [AIR_A,AIR_B]:
		act("support_station",c);g._process(0.);await process_frame
		assert(g.sim.structures.get(c,{}).get("powered",false),g.sim.message)
	center_base()
	verify_mix(AIR_CUE,[AIR_A,AIR_B])
	var existing:AudioStreamPlayer2D=audible(AIR_CUE).filter(func(slot):return slot.site==AIR_A)[0].voice
	await toggle(AIR_B);center_base()
	verify_mix(AIR_CUE,[AIR_A]);assert(audible(AIR_CUE)[0].voice==existing)
	verify_mix(POWER_CUE,[A,B])
	# A surveyed distant viewport fades out the actual sound owners.
	var far:=Vector2i(12,4)
	assert(g.sim.revealed.has(far))
	var extent:Vector2=g.world.focus_cells
	g.world.focus_cell(far,2.5);g.world.render(g.sim,0.)
	var sample:Dictionary=g._environment_audio.sample(g.sim,g.world.cam)
	assert(not sample.has(POWER_CUE) and not sample.has(AIR_CUE),str(sample))
	verify_mix(POWER_CUE,[]);verify_mix(AIR_CUE,[])
	g.world.focus_cells=extent
	center_base();verify_mix(POWER_CUE,[A,B]);verify_mix(AIR_CUE,[AIR_A])
	key(KEY_ESCAPE);g._process(.25)
	assert(g.paused and audible(POWER_CUE).is_empty() and audible(AIR_CUE).is_empty())
	key(KEY_ESCAPE);g._process(0.);center_base()
	verify_mix(POWER_CUE,[A,B]);verify_mix(AIR_CUE,[AIR_A])
	key(KEY_F5);assert(Save.read_slot().state.structures[AIR_B].get("manual_off",false))
	print("BASE_SPATIAL_AIR_DUAL_ACTUAL independent real air stations; one stopped, survivor keeps voice; pause and power state saved")
	g._stop_work_audio();await create_timer(.2).timeout;g.queue_free();await process_frame;await process_frame;quit()

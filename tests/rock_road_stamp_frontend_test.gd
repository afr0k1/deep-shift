extends SceneTree
# Original Windows PC: STAMP.LWS and actual ordinary power-path destruction.
# This scoped regression uses the extra M25 wall-emerge actor only.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const ROAD:=Vector2i(5,8)
const ROOT_ROAD:=Vector2i(4,8)
const PLANT:=Vector2i(3,9)
const SUPPORT:=Vector2i(6,8)
const APRON:=Vector2i(6,6)
const LAND:=Sim.ROCK_EMERGE_LANDING
var g
var hits:Array[Vector2i]=[]
var capture:AudioEffectCapture
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(1280,720)
		capture=AudioEffectCapture.new();capture.buffer_length=3.
		AudioServer.add_bus_effect(0,capture)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys()
	g.menu.mission_selected.emit("m25");g.set_process(false)
	assert(g.sim.classic_road_stamp() and _setup())
	g.sim.creature_audio_event.connect(func(cue,cell):if cue=="road_stamp":hits.append(cell))
	_move(LAND+Vector2i.RIGHT)
	assert(until(func():return g.sim.monsters.any(func(m):return m.has("road_stamp_remaining")),35.))
	var idx:int=g.sim.monsters.find_custom(func(m):return m.has("road_stamp_remaining"))
	assert(idx==3 and g.sim.monsters[idx].cell==ROAD and g.sim.monsters[idx].pos==Vector2(ROAD))
	assert(g.sim.roads[ROAD] and g.sim.structures[SUPPORT].powered and not g.sim.monsters[idx].road_stamp_hit)
	var ore:int=g.sim.ore
	assert(until(func():return g.sim.monsters[idx].road_stamp_remaining<=1.19,1.))
	assert(g.sim.roads[ROAD] and hits.is_empty())
	_focus()
	var model:Node3D=g.world._monster_models[idx]
	var phase:float=model.get_meta("road_stamp_progress")
	var foot:Vector3=model.get_node("Body/LegR/Foot").position
	assert(phase>.25 and foot.y>-.15 and model.get_node_or_null("RoadStampFragments")==null)
	g._open_pause_menu()
	for step in 4:g.world.render(g.sim,.1)
	assert(model.get_meta("road_stamp_progress")==phase and model.get_node("Body/LegR/Foot").position==foot and hits.is_empty())
	g._close_pause_menu()
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.ALL_ROCK_STAMPS_VERSION and slot.state.monsters[idx].has("road_stamp_remaining"))
	var bad:=slot.duplicate(true);bad.state.monsters[idx].road_stamp_heading=Vector2i(1,1);assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[idx].road_stamp_hit=true;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[idx].road_stamp_remaining=9.;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.erase("classic_road_stamp");assert(not Save._validate(bad))
	var remaining:float=g.sim.monsters[idx].road_stamp_remaining
	_resume()
	assert(g.sim.monsters[idx].road_stamp_remaining==remaining and hits.is_empty() and g.sim.roads[ROAD])
	_focus()
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	if capture!=null:capture.clear_buffer()
	assert(until(func():return g.sim.monsters[idx].road_stamp_hit,1.))
	assert(hits==[ROAD] and not g.sim.roads.has(ROAD) and g.sim.cells[ROAD]=="rubble" and g.sim.rubble_depth[ROAD]==1)
	assert(g.sim.roads[ROOT_ROAD] and not g.sim.structures[SUPPORT].powered and g.sim.structures[PLANT].powered and g.sim.ore==ore)
	if capture!=null:
		var stream:AudioStream=g._sound_bank.get_stream("road_stamp")
		assert(stream!=null and g._creature_voices.any(func(v):return v.playing and v.stream==stream))
		await create_timer(.32).timeout
		var samples:=capture.get_buffer(capture.get_frames_available())
		var peak:=0.;var energy:=0.
		for frame in samples:
			peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
			energy+=(frame.x*frame.x+frame.y*frame.y)*.5
		var rms:=sqrt(energy/maxi(1,samples.size()))
		print("STAMP_AUDIO actual bus ",samples.size()," peak ",peak," rms ",rms)
		assert(samples.size()>1000 and rms>.002 and peak<.95)
	assert(until(func():return g.sim.monsters[idx].road_stamp_remaining<=.72,1.))
	_focus()
	model=g.world._monster_models[idx]
	var fx:Node3D=model.get_node_or_null("RoadStampFragments")
	assert(fx!=null and fx.visible and fx.get_node("Paver0").visible and fx.get_node("PavementDust").visible)
	assert(not g.world.roads.has(ROAD) and g.world.roads.has(ROOT_ROAD) and not g.world.buildings[SUPPORT].powered)
	assert(not g.world._collapse_bursts.any(func(b):return b.cell==ROAD))
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-impact.png"))==OK)
	g.hud.save_requested.emit();slot=Save.read_slot()
	assert(slot.state.monsters[idx].road_stamp_hit and slot.state.cells[ROAD]=="rubble")
	var hit_remaining:float=g.sim.monsters[idx].road_stamp_remaining
	_resume()
	assert(g.sim.monsters[idx].road_stamp_remaining==hit_remaining and hits==[ROAD] and not g.sim.roads.has(ROAD))
	_focus()
	assert(g.world._monster_models[idx].get_node_or_null("RoadStampFragments")!=null)
	assert(until(func():return g.sim.monsters[idx].state=="gone",65.))
	assert(hits==[ROAD])
	_act("dig",ROAD)
	assert(until(func():return g.sim.cells[ROAD]=="floor",20.))
	assert(not g.sim.structures[SUPPORT].powered)
	_act("road",ROAD)
	assert(g.sim.roads[ROAD] and g.sim.structures[SUPPORT].powered and g.sim.ore==ore-1)
	print("ROAD_STAMP_RECOVERY_OK: one contact, 1 rubble, actual support outage and rebuilt network")
	# Genuine v67 before this rule. Same actual patrol traverses the road
	# without a stamp, not a silently upgraded old save.
	var old_path:="res://tests/fixtures/pre_rock_stamp_m25_v67.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.ROCK_WALL_EMERGE_VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_road_stamp() and g.sim.rock_wall_emergence()=="pending" and _setup())
		_move(LAND+Vector2i.RIGHT)
		assert(until(func():return g.sim.monsters.size()>3 and g.sim.monsters[3].cell==ROAD,35.))
		assert(g.sim.roads[ROAD] and g.sim.structures[SUPPORT].powered and not g.sim.monsters[3].has("road_stamp_remaining"))
		print("OLDER_V67_NO_STAMP_OK")
	# A powered fence placed on the actual approach repels the wall actor
	# before it can touch the road, without destroying the network.
	g.hud.menu_requested.emit();g.menu.mission_selected.emit("m25");hits.clear()
	assert(_setup())
	var fence:=Vector2i(5,7)
	_act("energy_fence",fence)
	assert(g.sim.structures.get(fence,{}).get("powered",false))
	_move(LAND+Vector2i.RIGHT)
	assert(until(func():return g.sim.monsters.size()>3 and g.sim.monsters[3].repelled,40.))
	assert(g.sim.monsters[3].cell==fence and hits.is_empty() and g.sim.roads[ROAD] and g.sim.structures[SUPPORT].powered)
	assert(until(func():return g.sim.monsters[3].state=="gone",40.))
	assert(g.sim.roads[ROAD] and g.sim.structures[SUPPORT].powered and hits.is_empty())
	print("POWERED_FENCE_PROTECTS_PATH_OK")
	print("ROCK_ROAD_STAMP_OK: actual contact, save before and after, pause, recovery, old slot")
	quit()
func _setup()->bool:
	g.set_process(false)
	if not g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	if not until(func():return not g.sim.piles.has(Vector2i(3,6)) and not g.sim.piles.has(Vector2i(5,6)),12.):return false
	g.hud.priority_requested.emit("toggle_auto_collect")
	_act("power_station",PLANT);_act("road",ROOT_ROAD);_act("road",ROAD);_act("support_station",SUPPORT)
	assert(g.sim.structures.get(SUPPORT,{}).get("powered",false) and g.sim.roads.get(ROAD,false))
	_act("dig",APRON)
	if not until(func():return g.sim.cells[APRON]!="ore",20.):return false
	assert(g.sim._monster_target_route({"kind":"rock","cell":LAND}).has(ROAD))
	return true
func _act(mode:String,c:Vector2i)->void:
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func _move(c:Vector2i)->void:
	var i:int=g.sim.workers.find_custom(func(w):return w.state=="idle" and w.vehicle=="")
	assert(i>=0)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.ground_command.emit(c)
	assert(g.sim.workers[i].state=="direct_move")
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func _resume()->void:
	g.hud.menu_requested.emit();g.menu.continue_requested.emit();g.set_process(false)
func _focus()->void:
	g.world.render(g.sim)
	var center:=Vector3(ROAD.x+.25,.32,ROAD.y)
	g.world.cam.position=center+Vector3(1.7,4.2,2.4);g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)

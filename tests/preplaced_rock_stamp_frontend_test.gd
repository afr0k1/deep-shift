extends SceneTree
# Original Windows PC: non-carrying Rock Monsters stomp Power Paths.
# A real northern patrol from M25 (not the extra wall-spawned actor).
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const ROAD:=Vector2i(4,5)
var g
var hits:Array[Vector2i]=[]
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys()
	_start();_hook();_setup(false)
	assert(g.sim.classic_all_rock_stamps() and g.sim.monsters.size()==3)
	assert(until(func():return g.sim.monsters.any(func(m):return m.has("road_stamp_remaining")),45.))
	var idx:int=g.sim.monsters.find_custom(func(m):return m.has("road_stamp_remaining"))
	assert(idx>=0 and idx<3 and g.sim.monsters[idx].cell==ROAD and g.sim.roads.has(ROAD))
	assert(until(func():return g.sim.monsters[idx].road_stamp_remaining<1.17,1.))
	_focus()
	var model:Node3D=g.world._monster_models[idx]
	assert(model.get_meta("road_stamp_progress")>.25 and model.get_node("Body/LegR/Foot").position.y>-.15)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.ALL_ROCK_STAMPS_VERSION and slot.state.monsters[idx].has("road_stamp_remaining"))
	var bad:=slot.duplicate(true);bad.state.erase("classic_all_rock_stamps");bad.version=Save.ROCK_ROAD_STAMP_VERSION
	assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[idx].road_stamp_heading=Vector2i(1,1);assert(not Save._validate(bad))
	bad=slot.duplicate(true)
	var other:Dictionary=bad.state.monsters[(idx+1)%3]
	for key in ["cell","pos","next","road_stamp_remaining","road_stamp_heading","road_stamp_hit","state"]:
		other[key]=bad.state.monsters[idx][key]
	assert(not Save._validate(bad))
	_resume()
	_focus()
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return g.sim.monsters[idx].road_stamp_hit,1.))
	assert(hits==[ROAD] and g.sim.cells[ROAD]=="rubble" and g.sim.rubble_depth[ROAD]==1 and not g.sim.roads.has(ROAD))
	g.hud.save_requested.emit();slot=Save.read_slot()
	assert(slot.state.monsters[idx].road_stamp_hit)
	_resume()
	assert(hits==[ROAD] and not g.sim.roads.has(ROAD))
	assert(until(func():return g.sim.monsters[idx].road_stamp_remaining<.72,1.))
	_focus()
	model=g.world._monster_models[idx]
	assert(model.get_node_or_null("RoadStampFragments")!=null)
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-impact.png"))==OK)
	assert(until(func():return not g.sim.monsters[idx].has("road_stamp_remaining"),2.))
	assert(hits.count(ROAD)==1)
	print("PREPLACED_STAMP_OK actor=",idx," actual contact once, old path physically gone")
	var old_path:="res://tests/fixtures/pre_preplaced_stamp_m25_v68.rrs"
	for arg in args:
		if arg.ends_with(".rrs"):old_path=arg
	var old:=Save.read_slot(old_path)
	assert(old.version==Save.ROCK_ROAD_STAMP_VERSION and g._restore_mission_slot(old))
	assert(not g.sim.classic_all_rock_stamps() and g.sim.classic_road_stamp())
	hits.clear()
	assert(until(func():return g.sim.monsters.any(func(m):return m.cell==ROAD),45.))
	assert(g.sim.roads.has(ROAD) and hits.is_empty() and not g.sim.monsters.any(func(m):return m.has("road_stamp_remaining")))
	print("GENUINE_V68_NO_PREPLACED_STAMP_OK")
	_start();_setup(true)
	assert(until(func():return g.sim.monsters.all(func(m):return m.repelled),45.))
	assert(g.sim.roads.has(Vector2i(4,6)) and hits.is_empty() and g.sim.structures[ROAD].powered)
	print("PREPLACED_FENCE_PROTECTION_OK all three repelled, paths intact")
	quit()
func _start():
	if g.world.visible:g.hud.menu_requested.emit()
	g.menu.mission_selected.emit("m25");g.set_process(false);hits.clear()
func _hook():
	g.sim.creature_audio_event.connect(func(cue,cell):if cue=="road_stamp":hits.append(cell))
func _resume():
	g.hud.menu_requested.emit();g.menu.continue_requested.emit();g.set_process(false)
func _setup(fenced:bool):
	act("power_station",Vector2i(3,9))
	for c in [Vector2i(4,8),Vector2i(4,7),Vector2i(4,6)]:act("road",c)
	act("energy_fence" if fenced else "road",ROAD)
	assert(g.sim.structures.get(ROAD,{}).get("powered",false) if fenced else g.sim.roads.has(ROAD))
	if not g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	assert(until(func():return not g.sim.piles.has(Vector2i(3,6)) and not g.sim.piles.has(Vector2i(5,6)),12.))
	g.hud.priority_requested.emit("toggle_auto_collect")
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		g.sim.advance(.05);g._update_fog()
	return check.call()
func _focus():
	g.world.render(g.sim)
	var center:=Vector3(ROAD.x,.32,ROAD.y)
	g.world.cam.position=center+Vector3(1.7,4.2,2.4);g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)

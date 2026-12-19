extends SceneTree
# Original fictional depot attack; the actual building integrity event is
# synchronized with the original-inspired swipe, not a cosmetic false hit.
const Game=preload("res://game/main.tscn")
const Save=preload("res://game/mission_save.gd")
const STORE:=Vector2i(3,7)
var g
var hits:=0
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.menu.mission_selected.emit("t08");g.set_process(false)
	assert(g.sim.classic_store_strike())
	g.sim.defense_store_struck.connect(func(c):if c==STORE:hits+=1)
	assert(until(func():return g.sim.monsters[0].has("store_strike_remaining"),30.))
	assert(hits==0 and not g.sim.defense_alert_active and not g.sim.structures[STORE].has("integrity"))
	assert(g.sim.monsters[0].cell==STORE and g.sim.monsters[0].state=="retreating")
	var m:Node3D=g.world._monster_models[0]
	assert(Vector2(m.position.x,m.position.z).distance_to(Vector2(STORE))>=.819)
	assert(until(func():return g.sim.monsters[0].store_strike_remaining<.53,1.))
	assert(hits==0 and not g.sim.structures[STORE].has("integrity") and m.get_node_or_null("StoreHitFlecks")==null)
	var arm:Node3D=m.get_node("Body/ArmR")
	var at:=arm.transform
	var remaining:float=g.sim.monsters[0].store_strike_remaining
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(arm.transform==at and g.sim.monsters[0].store_strike_remaining==remaining)
	g._close_pause_menu()
	await shot("windup")
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.STORE_STRIKE_VERSION and slot.state.monsters[0].store_strike_remaining==remaining)
	var bad:=slot.duplicate(true);bad.state.monsters[0].store_strike_remaining=5.;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[0].store_strike_outward=Vector2i(1,1);assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.mission_id="m25";assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	g.world.render(g.sim,.05);m=g.world._monster_models[0]
	assert(m.get_node("Body/ArmR").transform.is_equal_approx(at) and hits==0 and g.sim.monsters[0].store_strike_remaining==remaining)
	assert(until(func():return hits>0,1.))
	assert(hits==1 and g.sim.structures[STORE].integrity==90 and g.sim.defense_alert_active)
	assert(g.sim.crystals==1 and not g.sim.finished and g.sim.monsters_repelled==0)
	assert(m.get_meta("store_strike_progress")>.56 and m.get_node("Body/ArmR").rotation.x>.6)
	assert(m.get_node("StoreHitFlecks").visible)
	g.hud.select_mode("dig");g.world.tile_pressed.emit(STORE);g._sync_structure_inspection();g.hud.render(g.sim)
	assert(g.world._damage_markers.has(STORE))
	await shot("contact")
	g.hud.save_requested.emit();assert(Save.read_slot().state.monsters[0].has("store_strike_remaining"))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(until(func():return not g.sim.monsters[0].has("store_strike_remaining"),2.))
	assert(hits==1 and g.sim.structures[STORE].integrity==90)
	act("road",Vector2i(4,7));act("power_station",Vector2i(4,6));act("energy_fence",Vector2i(5,7))
	assert(g.sim.structures[Vector2i(5,7)].powered)
	assert(until(func():return g.sim.finished,35.) and g.sim.monsters_repelled==1 and hits==1 and g.sim.structures[STORE].integrity==90)
	var path:="res://tests/fixtures/pre_store_strike_t08_v31.rrs"
	if FileAccess.file_exists(path):
		var old:=Save.read_slot(path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old) and not g.sim.classic_store_strike())
		hits=0
		assert(until(func():return hits>0,2.) and hits==1 and not g.sim.monsters[0].has("store_strike_remaining") and g.sim.structures[STORE].integrity==90)
	print("STORE_STRIKE_ANIMATION_OK real hit at contact, no replay on Continue, 90% integrity, late fence victory, genuine v31")
	quit()
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog();g.world.render(g.sim,.05)
	return check.call()
func shot(label:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var center:=Vector3(STORE.x+.33,.50,STORE.y)
	g.world.cam.position=center+Vector3(.15,3.5,2.8);g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)

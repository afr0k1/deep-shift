extends SceneTree
# Original real southern-gallery encounter, this time with an empty miner.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var g
var scares:=0
func _initialize()->void:call_deferred("go")
func go()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m24");g.set_process(false)
	assert(g.sim.classic_bat_panic())
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	g.sim.creature_audio_event.connect(func(cue,_cell):if cue=="bat_scare":scares+=1)
	for cell in [Vector2i(1,8),Vector2i(1,9),Vector2i(1,10),Vector2i(1,11),Vector2i(2,11),Vector2i(3,11),Vector2i(4,11),Vector2i(4,12),Vector2i(5,12),Vector2i(6,12),Vector2i(7,12),Vector2i(8,12),Vector2i(9,12),Vector2i(10,12),Vector2i(11,12),Vector2i(11,13)]:
		g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.ground_command.emit(cell)
		assert(until(func():return g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==cell,8.),str(cell))
	assert(g.sim.workers[0].cargo.is_empty() and not g.sim.piles.has(Vector2i(11,13)))
	assert(until(func():return scares>0,30.))
	var w:Dictionary=g.sim.workers[0]
	var bat_index:int=g.sim.monsters.find_custom(func(m):return m.kind=="bat" and m.den==Vector2i(10,10))
	var bat:Dictionary=g.sim.monsters[bat_index]
	assert(w.state=="direct_move" and w.target!=w.cell and w.stun>0 and w.cargo.is_empty())
	var retreat:Vector2i=w.target
	assert(bat.follow_worker==0 and bat.follow_remaining>2.0)
	assert(not g.sim.piles.has(Vector2i(11,13)) and not g.sim.piles.has(retreat))
	g.sim.advance(.14);g._update_fog()
	for _i in 8:g.world.render(g.sim,.06)
	assert(g.world._bat_panic_poses.has(0))
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(11,.3,13)
		g.world.cam.position=center+Vector3(-2.2,3.8,2.2);g.world.cam.look_at(center);g.world.refresh_cutaway()
		g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and slot.state.monsters[bat_index].follow_worker==0)
	var bad:=slot.duplicate(true);bad.state.monsters[bat_index].follow_worker=999
	assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[bat_index].follow_remaining=9.
	assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.monsters[bat_index].follow_worker==0 and g.sim.monsters[bat_index].follow_remaining==slot.state.monsters[bat_index].follow_remaining)
	assert(until(func():return g.sim.workers[0].cell==retreat and g.sim.workers[0].state=="idle",5.))
	assert(until(func():return g.sim.monsters[bat_index].cell==retreat,2.),str(g.sim.monsters[bat_index]))
	assert(scares==1,"cooldown retains one actual scare")
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		g._process(0.)
		var center:=Vector3(retreat.x,.30,retreat.y)
		g.world.cam.position=center+Vector3(-2.2,3.8,2.2);g.world.cam.look_at(center);g.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Pursuit.png"))==OK)
	assert(until(func():return not g.sim.monsters[bat_index].has("follow_worker"),3.))
	# Previous genuine v56 no-cargo contact stuns but does not change order.
	var old_path:="res://tests/fixtures/pre_bat_panic_m24_v56.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.BAT_DROP_VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_bat_panic() and g.sim.classic_bat_drop())
		scares=0;assert(until(func():return scares>0,5.))
		assert(g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==Vector2i(11,13) and g.sim.workers[0].stun>0)
		assert(not g.sim.monsters[bat_index].has("follow_worker"))
	print("BAT_EMPTY_PANIC_OK native empty-miner escape, one actor pursuit, save and corrupt target rejection, cooldown, old v56 unaffected")
	quit()
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()

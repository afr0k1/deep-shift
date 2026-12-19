extends SceneTree
# Original Ice Spy goal remains 25 stock. Real southern approach and crystal.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var g
var frightened:=false
var crunches:=0
func _initialize()->void:call_deferred("go")
func go()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m15");g.set_process(false)
	assert(g.sim.classic_ice_meal() and g.sim.goal==25 and g.sim.stored_crystal_goal)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	for wall in [Vector2i(11,7),Vector2i(15,7)]:
		for x in (range(4,11) if wall.x==11 else range(11,15)):
			var cell:=Vector2i(x,7)
			g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.ground_command.emit(cell)
			assert(until(func():return g.sim.workers[0].state=="idle" and g.sim.workers[0].cell==cell,12.))
		g.hud.select_mode("dig");g.world.tile_pressed.emit(wall)
		assert(until(func():return g.sim.cells[wall] in ["floor","rubble"],35.))
	assert(g.sim.piles[Vector2i(15,7)].crystal==1)
	assert(until(func():return g.sim.elapsed_active_seconds()>=26.,30.))
	g.sim.ice_frightened.connect(func(i):if i==0:frightened=true)
	g.sim.creature_audio_event.connect(func(cue,_cell):if cue=="monster_crunch":crunches+=1)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.pile_command.emit(Vector2i(15,7))
	var before:int=g.sim.crystals
	for _i in 600:
		g.sim.advance(1./30.);g._update_fog()
		if frightened:break
	assert(frightened and g.sim.crystals==before and not g.sim.finished and g.sim.goal==25)
	var point:Vector2i=g.sim.monsters[0].ice_loose_target
	assert(g.sim.piles[point].crystal==1 and g.sim.workers[0].cargo.is_empty())
	g.hud.save_requested.emit();assert(Save.read_slot().version==Save.ICE_SPY_MEAL_VERSION)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.piles[point].crystal==1 and g.sim.goal==25)
	assert(until(func():return g.sim.monsters[0].has("ice_meal_remaining"),5.))
	assert(crunches==0 and not g.sim.piles.has(point))
	g.sim.advance(.35);g._update_fog()
	for _i in 8:g.world.render(g.sim,.05)
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var monster:Node3D=g.world._monster_models[0]
		assert(monster.has_node("IceMealCrystal"))
		var center:=Vector3(point.x,.45,point.y)
		g.world.cam.position=center-monster.global_transform.basis.z.normalized()*2.65+monster.global_transform.basis.x.normalized()*.65+Vector3.UP*2.6
		g.world.cam.look_at(center);g.world.refresh_cutaway()
		g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return crunches>0,5.))
	assert(crunches==1 and g.sim.crystals==before and g.sim.delivered_crystals==0 and not g.sim.finished)
	var old_path:="res://tests/fixtures/pre_ice_meal_m15_v31.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_ice_meal() and g.sim.workers[0].cargo=="crystal")
		assert(until(func():return g.sim.workers[0].stun>0,8.))
		assert(g.sim.workers[0].cargo=="crystal")
	print("ICE_SPY_REAL_MEAL_OK real drop and bite in M15, 25 quota preserved, old v31 unchanged")
	quit()
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()

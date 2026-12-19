extends SceneTree
# Original Frozen Frenzy: genuine miner 1 mines and carries real EC.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const SOURCE:=Vector2i(11,13)
var g
var crunches:=0
var consumed_cell:=Vector2i(-1,-1)
var frightened:=false
func _initialize()->void:call_deferred("go")
func go()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m09");g.set_process(false)
	assert(g.sim.classic_ice_drop())
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	for wall in [Vector2i(8,13),SOURCE]:
		g.hud.select_mode("dig");g.world.tile_pressed.emit(wall)
		assert(until(func():return g.sim.cells[wall] in ["floor","rubble"],30.))
	assert(g.sim.piles[SOURCE].crystal==1 and g.sim.workers[1].cell==Vector2i(10,13))
	g.hud.select_mode("dig");g.world.miner_pressed.emit(1);g.world.pile_command.emit(SOURCE)
	assert(until(func():return g.sim.workers[1].state=="hauling" and g.sim.workers[1].cargo=="crystal",8.))
	g.sim.ice_frightened.connect(func(i):if i==1:frightened=true)
	g.sim.creature_audio_event.connect(_event)
	var before:int=g.sim.crystals
	var credit:int=g.sim.delivered_crystals
	for _i in 600:
		g.sim.advance(1./30.);g._update_fog()
		if frightened:break
	assert(frightened and crunches==0)
	var mon:Dictionary=g.sim.monsters[0]
	var point:Vector2i=mon.ice_loose_target
	assert(g.sim.piles[point].crystal==1 and g.sim.crystals==before and g.sim.delivered_crystals==credit and not g.sim._paused_piles.has(point))
	assert(g.sim.workers[1].cargo.is_empty() and g.sim.workers[1].stun>0 and g.sim.workers[1].get("ice_escape",false) and mon.state=="roaming")
	g._process(0.)
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(point.x,.45,point.y)
		g.world.cam.position=center+Vector3(2.3,4.0,2.3);g.world.cam.look_at(center);g.world.refresh_cutaway()
		g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.ICE_MEAL_VERSION and slot.state.monsters[0].ice_loose_target==point and slot.state.workers[1].ice_escape)
	var bad:=slot.duplicate(true);bad.state.monsters[0].ice_loose_target=Vector2i(99,99);assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.monsters[0].ice_loose_target==point and g.sim.piles[point].crystal==1)
	assert(until(func():return g.sim.monsters[0].has("ice_meal_remaining"),5.))
	assert(crunches==0 and not g.sim.piles.has(point) and g.sim.crystals==before)
	var pos:Vector2=g.sim.monsters[0].pos
	g.sim.advance(.36);g._update_fog()
	for _i in 8:g.world.render(g.sim,.05)
	assert(g.sim.monsters[0].pos.is_equal_approx(pos) and crunches==0)
	var monster:Node3D=g.world._monster_models[0]
	var held:Node3D=monster.get_node_or_null("IceMealCrystal")
	assert(held!=null and held.visible)
	var at:Vector3=held.position
	var remain:float=g.sim.monsters[0].ice_meal_remaining
	g._open_pause_menu();g.world.render(g.sim,.05)
	assert(g.sim.monsters[0].ice_meal_remaining==remain and held.position.is_equal_approx(at))
	g._close_pause_menu()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
		var center:=Vector3(point.x,.45,point.y)
		var front:Vector3=-monster.global_transform.basis.z.normalized()
		var right:Vector3=monster.global_transform.basis.x.normalized()
		g.world.cam.position=center+front*2.65+right*.65+Vector3.UP*2.6;g.world.cam.look_at(center);g.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Eating.png"))==OK)
	g.hud.save_requested.emit();var meal_slot:=Save.read_slot()
	assert(meal_slot.version==Save.ICE_MEAL_VERSION and meal_slot.state.monsters[0].ice_meal_remaining==remain)
	bad=meal_slot.duplicate(true);bad.state.monsters[0].ice_meal_remaining=5.;assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.monsters[0].ice_meal_remaining==remain and not g.sim.piles.has(point))
	assert(until(func():return crunches>0,5.))
	assert(crunches==1 and consumed_cell==point and not g.sim.piles.has(point) and g.sim.crystals==before and g.sim.delivered_crystals==credit)
	assert(g.sim.monsters[0].state=="retreating" and not g.sim.monsters[0].has("ice_loose_target"))
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		g._process(0.)
		var center:=Vector3(point.x,.45,point.y)
		g.world.cam.position=center+Vector3(2.3,4.0,2.3);g.world.cam.look_at(center);g.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-After.png"))==OK)
	assert(g.sim.monsters[0].ice_meal_remaining<=g.sim.ICE_MEAL_CRUNCH_AT)
	g.hud.save_requested.emit();assert(Save.read_slot().state.monsters[0].ice_meal_remaining<=g.sim.ICE_MEAL_CRUNCH_AT)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(until(func():return not g.sim.monsters[0].has("ice_meal_remaining"),3.))
	assert(crunches==1)
	var old_meal_path:="res://tests/fixtures/pre_ice_meal_m09_v59.rrs"
	if FileAccess.file_exists(old_meal_path):
		var old_meal:=Save.read_slot(old_meal_path)
		assert(old_meal.version==Save.ICE_DROP_VERSION and g._restore_mission_slot(old_meal))
		assert(g.sim.classic_ice_drop() and not g.sim.classic_ice_meal())
		crunches=0
		assert(until(func():return crunches>0,5.))
		assert(not g.sim.monsters[0].has("ice_meal_remaining"))
	# Authentic pre-change v31 at the same route with a held crystal.
	var old_path:="res://tests/fixtures/pre_ice_drop_m09_v31.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_ice_drop() and g.sim.workers[1].cargo=="crystal")
		assert(until(func():return g.sim.workers[1].stun>0,12.))
		assert(g.sim.workers[1].cargo=="crystal" and not g.sim.monsters[0].has("ice_loose_target"))
	print("ICE_REAL_MEAL_OK actual drop, pickup and mouth pose, saved meal, one crunch, unchanged stock, genuine v59/v31")
	quit()
func _event(cue:String,cell:Vector2i)->void:
	if cue=="monster_crunch":crunches+=1;consumed_cell=cell
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()

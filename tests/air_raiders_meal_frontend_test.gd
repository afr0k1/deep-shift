extends SceneTree
# Original Air Raiders: 40 stored crystals, finite air, ice monsters.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const GAP:=Vector2i(2,8)
const SOURCE:=Vector2i(4,4)
var g
var frightened:=false
var crunches:=0
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m21");g.set_process(false)
	assert(g.sim.classic_ice_meal() and g.sim.goal==40 and g.sim.oxygen_economy and g.sim.stored_crystal_goal)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	act("dig",GAP);assert(until(func():return g.sim.cells[GAP]=="floor",18.))
	act("road",GAP);assert(g.sim.oxygen_rate()>=0.0 and g.sim.structures[Vector2i(1,8)].powered)
	act("dig",SOURCE);assert(until(func():return g.sim.cells[SOURCE] in ["floor","rubble"],28.))
	assert(g.sim.piles[SOURCE].crystal==1 and g.sim.workers[1].cell==Vector2i(4,5))
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.ground_command.emit(Vector2i(4,10))
	assert(until(func():return g.sim.workers[0].cell==Vector2i(4,10) and g.sim.workers[0].state=="idle",8.))
	assert(until(func():return g.sim.elapsed_active_seconds()>=19.5,25.))
	g.sim.ice_frightened.connect(func(i):if i==1:frightened=true)
	g.sim.creature_audio_event.connect(func(cue,_cell):if cue=="monster_crunch":crunches+=1)
	g.hud.select_mode("dig");g.world.miner_pressed.emit(1);g.world.pile_command.emit(SOURCE)
	var before:int=g.sim.crystals
	var credit:int=g.sim.delivered_crystals
	assert(until(func():return frightened,5.))
	var point:Vector2i=g.sim.monsters[0].ice_loose_target
	assert(g.sim.piles[point].crystal==1 and g.sim.workers[1].cargo.is_empty() and g.sim.workers[1].ice_escape)
	assert(g.sim.crystals==before and g.sim.delivered_crystals==credit and g.sim.oxygen_rate()>=0.0 and g.sim.structures[Vector2i(1,8)].powered)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.AIR_RAIDERS_MEAL_VERSION and slot.state.monsters[0].ice_loose_target==point)
	var bad:=slot.duplicate(true);bad.state.goal=25;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.mission_id="m15";assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(g.sim.piles[point].crystal==1 and g.sim.goal==40 and g.sim.oxygen_rate()>=0. and g.sim.structures[Vector2i(1,8)].powered)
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
	g.hud.save_requested.emit();assert(Save.read_slot().version==Save.AIR_RAIDERS_MEAL_VERSION)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(until(func():return crunches>0,5.))
	assert(crunches==1 and g.sim.crystals==before and g.sim.delivered_crystals==credit and not g.sim.finished and g.sim.oxygen_rate()>=0. and g.sim.structures[Vector2i(1,8)].powered)
	# Recover after the actual lost crystal and finish using ordinary orders.
	if DisplayServer.get_name()=="headless":
		act("energy_fence",Vector2i(2,7))
		if not g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
		for gate in [Vector2i(10,6),Vector2i(21,3)]:
			act("dig",gate)
			assert(until(func():return g.sim.cells[gate] in ["floor","rubble"],35.))
		g.hud.priority_requested.emit("prioritize_haul")
		for wave in 70:
			var choices:=[]
			var lengths:={}
			for p in g.sim.cells:
				if g.sim.cells[p]!="crystal" or not g.sim.revealed.has(p) or g.sim.queued.has(p):continue
				var path=g.sim._route(g.sim.base,p,true)
				if path!=null:choices.append(p);lengths[p]=path.size()
			choices.sort_custom(func(a,b):return lengths[a]<lengths[b])
			for p in choices.slice(0,maxi(0,11-g.sim.queued.size())):act("dig",p)
			if until(func():return g.sim.finished,4.6):break
			assert(not g.sim.failed)
		assert(g.sim.finished and not g.sim.failed and g.sim.crystals==40)
		print("AIR_RAIDERS_RECOVERY_WIN 40/40 after real monster meal; air=",g.sim.oxygen_remaining)
	var old_path:="res://tests/fixtures/pre_ice_meal_m21_v31.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_ice_meal() and g.sim.workers[1].cargo=="crystal")
		assert(until(func():return g.sim.workers[1].stun>0,8.))
		assert(g.sim.workers[1].cargo=="crystal")
	print("AIR_RAIDERS_REAL_MEAL_OK real drop and bite, 40 quota and air preserved, old v31 unchanged")
	quit()
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()

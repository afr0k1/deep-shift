extends SceneTree
# Original Lava Laughter: actual stock-triggered first wave, loose crystal and recovery.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const SOURCE:=Vector2i(3,4)
var g
var crunches:=0
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m17");g.set_process(false)
	assert(g.sim.classic_lava_meal() and g.sim.goal==30 and g.sim.stored_crystal_goal)
	assert(g.sim.monsters.is_empty() and g.sim.oxygen_remaining==200.)
	for cell in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(10,2)]:act("dig",cell)
	assert(until(func():return g.sim.stock_lava_ambushes[0].triggered,70.))
	assert(g.sim.crystals==10 and g.sim.monsters.size()==1 and g.sim.monsters[0].state=="warning" and not g.sim.stock_lava_ambushes[1].triggered)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	g.hud.select_mode("dig");g.world.tile_pressed.emit(SOURCE)
	assert(until(func():return g.sim.piles.has(SOURCE),10.))
	assert(g.sim.piles[SOURCE].crystal==1)
	g.sim.creature_audio_event.connect(func(cue,cell):if cue=="monster_crunch" and cell==SOURCE:crunches+=1)
	var before:int=g.sim.crystals
	var credit:int=g.sim.delivered_crystals
	assert(until(func():return g.sim.monsters.any(func(m):return m.cell==SOURCE and m.has("lava_meal_remaining")),50.))
	var idx:int=g.sim.monsters.find_custom(func(m):return m.cell==SOURCE and m.has("lava_meal_remaining"))
	assert(idx>=0 and crunches==0 and not g.sim.piles.has(SOURCE))
	assert(g.sim.crystals==before and g.sim.delivered_crystals==credit)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_LAUGHTER_MEAL_VERSION and slot.state.monsters[idx].has("lava_meal_remaining"))
	var bad:=slot.duplicate(true);bad.state.monsters[idx].lava_meal_remaining=5.;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.mission_id="m25";assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.version=Save.LAVA_MEAL_VERSION;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.stock_lava_ambushes[1].threshold=21;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[idx].lava_meal_heading=Vector2i(1,1);assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(not g.sim.piles.has(SOURCE) and g.sim.monsters[idx].has("lava_meal_remaining") and crunches==0)
	var pos:Vector2=g.sim.monsters[idx].pos
	g.sim.advance(.35);g._update_fog()
	for _i in 8:g.world.render(g.sim,.05)
	assert(g.sim.monsters[idx].pos==pos and crunches==0)
	assert(g.sim.monsters[idx].lava_meal_heading==slot.state.monsters[idx].lava_meal_heading)
	var m:Node3D=g.world._monster_models[idx]
	var held:Node3D=m.get_node_or_null("LavaMealCrystal")
	assert(held!=null and held.visible)
	var at:=held.position
	g._open_pause_menu();g.world.render(g.sim,.05);assert(held.position==at);g._close_pause_menu()
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(SOURCE.x,.45,SOURCE.y)
		var offsets:=[Vector3(0.,3.8,2.8),Vector3(-1.6,4.4,1.9),Vector3(1.7,4.0,2.4),Vector3(0.,6.,.4),Vector3(2.8,3.8,-1.),Vector3(2.8,4.6,0.)]
		for shot in offsets.size():
			g.world.cam.position=center+offsets[shot]
			g.world.cam.look_at(center);g.world.refresh_cutaway()
			g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+str(shot)+".png"))==OK)
	assert(until(func():return crunches>0,3.))
	assert(crunches==1 and g.sim.crystals==before and g.sim.delivered_crystals==credit)
	g.hud.save_requested.emit();assert(Save.read_slot().state.monsters[idx].has("lava_meal_remaining"))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	assert(until(func():return not g.sim.monsters[idx].has("lava_meal_remaining"),4.))
	assert(crunches==1)
	if DisplayServer.get_name()=="headless":
		act("power_station",Vector2i(3,7));act("energy_fence",Vector2i(4,8))
		assert(not g.sim.structures.has(Vector2i(4,8)) and g.sim.construction_sites[Vector2i(4,8)].portable_fence)
		assert(until(func():return g.sim.structures.get(Vector2i(4,8),{}).get("powered",false),8.))
		if not g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
		var gate:=Vector2i(13,10)
		assert(g.sim.revealed.has(gate) and g.sim.cells[gate]=="wall")
		act("dig",gate)
		assert(until(func():return g.sim.cells[gate] in ["floor","rubble"],35.))
		g.hud.priority_requested.emit("prioritize_haul")
		for wave in 100:
			var choices:=[]
			var lengths:={}
			for p in g.sim.cells:
				if g.sim.cells[p] not in ["crystal","ore"] or not g.sim.revealed.has(p) or g.sim.queued.has(p):continue
				var path=g.sim._route(g.sim.base,p,true)
				if path!=null:choices.append(p);lengths[p]=path.size()+(8 if g.sim.cells[p]=="ore" else 0)
			choices.sort_custom(func(a,b):return lengths[a]<lengths[b])
			for p in choices.slice(0,maxi(0,9-g.sim.queued.size())):act("dig",p)
			if until(func():return g.sim.finished,4.6):break
			assert(not g.sim.failed)
		assert(g.sim.finished and not g.sim.failed and g.sim.crystals==30 and g.sim.stock_lava_ambushes[1].triggered and g.sim.oxygen_remaining>85.)
		print("LAVA_LAUGHTER_RECOVERY_WIN 30/30 after actual lava meal; remaining air=",g.sim.oxygen_remaining)

	var old_path:="res://tests/fixtures/pre_lava_meal_m17_v31.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_lava_meal() and g.sim.piles.has(SOURCE))
		crunches=0
		assert(until(func():return not g.sim.piles.has(SOURCE),20.))
		assert(crunches==1 and g.sim.monsters.all(func(mon):return not mon.has("lava_meal_remaining")))
	print("LAVA_LAUGHTER_MEAL_OK actual mined EC picked and consumed once, pause/save, old v31")
	quit()
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()

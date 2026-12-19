extends SceneTree
# Original Rocky Horror: physical mineral and actual patrol.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const SOURCE:=Vector2i(5,5)
var g
var crunches:=0
var _last_display: Dictionary={}
var _display_steps:=0
var _max_display_step:=0.
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m25");g.set_process(false)
	assert(g.sim.classic_rock_meal() and g.sim.goal==50 and g.sim.stored_crystal_goal)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	g.hud.select_mode("dig");g.world.tile_pressed.emit(SOURCE)
	assert(until(func():return g.sim.piles.has(SOURCE),10.))
	assert(g.sim.piles[SOURCE].crystal==1)
	g.sim.creature_audio_event.connect(func(cue,cell):if cue=="monster_crunch" and cell==SOURCE:crunches+=1)
	var before:int=g.sim.crystals
	var credit:int=g.sim.delivered_crystals
	assert(until(func():return g.sim.monsters.any(func(m):return m.cell==SOURCE and m.has("rock_meal_remaining")),50.))
	var idx:int=g.sim.monsters.find_custom(func(m):return m.cell==SOURCE and m.has("rock_meal_remaining"))
	assert(idx>=0 and crunches==0 and not g.sim.piles.has(SOURCE))
	assert(g.sim.crystals==before and g.sim.delivered_crystals==credit)
	g.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.ALL_ROCK_STAMPS_VERSION and slot.state.monsters[idx].has("rock_meal_remaining"))
	var bad:=slot.duplicate(true);bad.state.monsters[idx].rock_meal_remaining=5.;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.mission_id="m23";assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[idx].rock_meal_heading=Vector2i(1,1);assert(not Save._validate(bad))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit();_last_display.clear()
	assert(not g.sim.piles.has(SOURCE) and g.sim.monsters[idx].has("rock_meal_remaining") and crunches==0)
	var pos:Vector2=g.sim.monsters[idx].pos
	g.sim.advance(.35);g._update_fog()
	for _i in 8:g.world.render(g.sim,.05)
	assert(g.sim.monsters[idx].pos==pos and crunches==0)
	assert(g.sim.monsters[idx].rock_meal_heading==slot.state.monsters[idx].rock_meal_heading)
	var m:Node3D=g.world._monster_models[idx]
	# Actual encounter: the eating creature remains anchored, but the
	# approaching pair now has visible shoulder clearance. Simulation state
	# must remain unchanged across render-only adjustments and pause.
	var before_render: Array=g.sim.monsters.duplicate(true)
	var actual_positions: Array[Vector2]=[]
	var shown_positions: Array[Vector2]=[]
	for index in g.sim.monsters.size():
		var creature: Dictionary=g.sim.monsters[index]
		if not g.world._monster_models.has(index):continue
		var body: Node3D=g.world._monster_models[index]
		if not body.visible:continue
		var shown:=Vector2(body.position.x,body.position.z)
		var actual:Vector2=creature.pos
		assert(shown.distance_to(actual)<=.901)
		if index==idx:assert(shown.is_equal_approx(actual))
		if shown.distance_to(actual)>.001:assert(g.world._rock_clearance_floor(g.sim,shown))
		actual_positions.append(actual);shown_positions.append(shown)
	assert(actual_positions.size()==3)
	var minimum_actual:=10.
	var minimum_shown:=10.
	for i in actual_positions.size():
		for j in range(i+1,actual_positions.size()):
			minimum_actual=minf(minimum_actual,actual_positions[i].distance_to(actual_positions[j]))
			minimum_shown=minf(minimum_shown,shown_positions[i].distance_to(shown_positions[j]))
	print("CROWD_CLEARANCE actual=",minimum_actual," display=",minimum_shown," actual=",actual_positions," display=",shown_positions)
	assert(minimum_actual<.5 and minimum_shown>=.95)
	assert(g.sim.monsters==before_render)
	g._open_pause_menu()
	for step in 4:g.world.render(g.sim,.1)
	for index in g.sim.monsters.size():
		var body: Node3D=g.world._monster_models[index]
		assert(Vector2(body.position.x,body.position.z).is_equal_approx(shown_positions[index]))
	g._close_pause_menu()
	var held:Node3D=m.get_node_or_null("RockMealCrystal")
	assert(held!=null and held.visible)
	var at:=held.position
	g._open_pause_menu();g.world.render(g.sim,.05);assert(held.position==at);g._close_pause_menu()
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(SOURCE.x,.45,SOURCE.y)
		var offsets:=[Vector3(0.,3.8,2.8),Vector3(-1.6,4.4,1.9),Vector3(1.7,4.0,2.4),Vector3(0.,6.,.4)]
		for shot in offsets.size():
			g.world.cam.position=center+offsets[shot]
			g.world.cam.look_at(center);g.world.refresh_cutaway()
			g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+str(shot)+".png"))==OK)
	assert(until(func():return crunches>0,3.))
	assert(crunches==1 and g.sim.crystals==before and g.sim.delivered_crystals==credit)
	g.hud.save_requested.emit();assert(Save.read_slot().state.monsters[idx].has("rock_meal_remaining"))
	g.hud.menu_requested.emit();g.menu.continue_requested.emit();_last_display.clear()
	assert(until(func():return not g.sim.monsters[idx].has("rock_meal_remaining"),4.))
	assert(crunches==1)
	var old_path:="res://tests/fixtures/pre_rock_meal_m25_v31.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.VERSION and g._restore_mission_slot(old))
		assert(not g.sim.classic_rock_meal() and g.sim.piles.has(SOURCE))
		crunches=0
		assert(until(func():return not g.sim.piles.has(SOURCE),12.))
		assert(crunches==1 and g.sim.monsters.all(func(mon):return not mon.has("rock_meal_remaining")))
	assert(_display_steps>30 and _max_display_step<.27)
	print("CROWD_MOTION_OK steps=",_display_steps," max_step=",_max_display_step)
	print("ROCK_MEAL_OK actual mined EC picked and consumed once, pause/save, old v31")
	quit()
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
		if g.sim.classic_rock_meal() and g.sim.elapsed_active_seconds()>24.:
			g.world.render(g.sim,.05)
			for index in g.sim.monsters.size():
				var body: Node3D=g.world._monster_models.get(index)
				if not is_instance_valid(body) or not body.visible:
					_last_display.erase(index);continue
				var at:=Vector2(body.position.x,body.position.z)
				var actual:Vector2=g.sim.monsters[index].pos
				assert(at.distance_to(actual)<=.901)
				var cell:=Vector2i(roundi(at.x),roundi(at.y))
				assert(g.world._revealed(g.sim,cell) and g.sim.cells.get(cell,"") in ["floor","base","rubble"])
				if _last_display.has(index):
					_max_display_step=maxf(_max_display_step,at.distance_to(_last_display[index]))
					_display_steps+=1
				_last_display[index]=at
	return check.call()

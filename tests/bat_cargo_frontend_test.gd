extends SceneTree
# Actual M24 patrol contact, no injected worker, cargo, bat or resource.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const WALL:=Vector2i(11,14)
var game
var scares:=0
var scare_cell:=Vector2i(-1,-1)
var before_crystals:=0
var had_cargo:=false
func _initialize()->void:call_deferred("go")
func go()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.completed=Campaign.PLAYABLE.keys();game.menu.mission_selected.emit("m24");game.set_process(false)
	assert(game.sim.classic_bat_drop())
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	game.sim.creature_audio_event.connect(_scare)
	for cell in [Vector2i(1,8),Vector2i(1,9),Vector2i(1,10),Vector2i(1,11),Vector2i(2,11),Vector2i(3,11),Vector2i(4,11),Vector2i(4,12),Vector2i(5,12),Vector2i(6,12),Vector2i(7,12),Vector2i(8,12),Vector2i(9,12),Vector2i(10,12),Vector2i(11,12),Vector2i(11,13)]:
		game.hud.select_mode("dig");game.world.miner_pressed.emit(0);game.world.ground_command.emit(cell)
		assert(until(func():return game.sim.workers[0].state=="idle" and game.sim.workers[0].cell==cell,8.0),str(cell))
	game.hud.select_mode("dig");game.world.tile_pressed.emit(WALL)
	assert(until(func():return game.sim.piles.has(WALL),35.))
	assert(game.sim.piles[WALL].crystal==1)
	assert(until(func():return game.sim.elapsed_active_seconds()>=19.8,25.))
	game.hud.select_mode("dig");game.world.miner_pressed.emit(0);game.world.pile_command.emit(WALL)
	for _i in 80:
		var w:Dictionary=game.sim.workers[0]
		if w.state=="hauling" and w.cargo=="crystal":had_cargo=true
		before_crystals=game.sim.crystals
		game.sim.advance(.05);game._update_fog()
		if scares>0:break
	assert(had_cargo and scares==1 and scare_cell==Vector2i(11,13))
	var w:Dictionary=game.sim.workers[0]
	assert(w.cargo=="" and w.cargo_units.is_empty() and w.stun>0 and w.state=="direct_move",str(w))
	assert(game.sim.crystals==before_crystals and not game.sim.piles.has(WALL))
	var dropped:Vector2i=w.cell
	assert(game.sim.piles.get(dropped,{}).get("crystal",0)==1 and not game.sim._paused_piles.has(dropped))
	assert(game.sim._route(dropped,w.target,false)==[w.target])
	var escaped:Vector2i=w.target
	assert(game.world._bat_panic_poses.has(0))
	game.sim.advance(.16);game._update_fog()
	for _i in 8:game.world.render(game.sim,.06)
	var actor:Node3D=game.world.miners[0]
	var suit:Node3D=actor.get_node("Suit")
	var arm:Node3D=suit.get_node("ArmLeft")
	assert(arm.rotation.x< -1.35,"actual visible frightened arm "+str(arm.rotation.x))
	var flock_index:int=game.sim.monsters.find_custom(func(m):return m.kind=="bat" and m.den==Vector2i(10,10))
	assert(game.world._monster_models.has(flock_index))
	var flock:Node3D=game.world._monster_models[flock_index]
	assert(flock.get_child_count()==5 and flock.get_node("Bat0").scale.x<.4)
	assert(flock.get_node("Bat0").position!=flock.get_node("Bat1").position)
	var wing:Node3D=flock.get_node("Bat0/Flight/WingL")
	var frozen_wing:=wing.rotation
	var frozen_member:Vector3=flock.get_node("Bat0").position
	game._open_pause_menu();game.world.render(game.sim,.06)
	assert(wing.rotation.is_equal_approx(frozen_wing) and flock.get_node("Bat0").position.is_equal_approx(frozen_member))
	game._close_pause_menu()
	game._process(0.)
	game.world.focus_cell(dropped,4.0)
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(dropped.x,.30,dropped.y)
		game.world.cam.position=center+Vector3(-2.2,3.8,2.2);game.world.cam.look_at(center);game.world.refresh_cutaway()
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and slot.state.piles[dropped].crystal==1 and slot.state.workers[0].state=="direct_move")
	var invalid:=slot.duplicate(true);invalid.state.classic_bat_drop=false;assert(not Save._validate(invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.classic_bat_drop() and game.sim.piles[dropped].crystal==1 and game.world._bat_panic_poses.is_empty())
	assert(until(func():return game.sim.workers[0].state=="idle" and game.sim.workers[0].cell==escaped,8.))
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		game._process(0.)
		var center:=Vector3(dropped.x,.30,dropped.y)
		game.world.cam.position=center+Vector3(-2.2,3.8,2.2);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Dropped.png"))==OK)
	# Ordinary collection is available again, without any command to unpause.
	game.hud.select_mode("dig");game.world.miner_pressed.emit(0);game.world.pile_command.emit(dropped)
	assert(game.sim.workers[0].state=="collecting")
	assert(until(func():return game.sim.workers[0].cargo=="crystal" or game.sim.delivered_crystals>slot.state.delivered_crystals,12.))
	# The actual v266 mid-carry slot retains the original stun-only behavior.
	var old_path:="res://tests/fixtures/pre_bat_drop_m24_v53.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.BUILDING_RETURN_VERSION and game._restore_mission_slot(old))
		assert(not game.sim.classic_bat_drop() and game.sim.workers[0].cargo=="crystal")
		scares=0
		assert(until(func():return scares>0,5.))
		assert(game.sim.workers[0].cargo=="crystal" and game.sim.workers[0].state=="hauling" and game.sim.workers[0].stun>0)
	print("BAT_CARGO_REAL_OK actual M24 capture, safe escape, physical mineral remains, saved and recollected, old v53 stun preserved")
	quit(0)
func _scare(cue:String,cell:Vector2i)->void:
	if cue=="bat_scare":scares+=1;scare_cell=cell
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if game.sim.failed:return false
		game.sim.advance(.05);game._update_fog()
	return check.call()

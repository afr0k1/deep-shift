extends SceneTree
# Original preplaced rock monster UNCURL/Wake_up activity; our floor den
# reconstruction must not add a wall opening or change the tutorial goal.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var g
var roars:=0
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("t08");g.set_process(false)
	var den:Vector2i=g.sim.monsters[0].den
	assert(g.sim.cells[den]=="floor" and g.sim.monsters[0].warning>11.)
	var geometry:Dictionary=g.sim.cells.duplicate()
	g.sim.creature_audio_event.connect(func(cue,_cell):if cue=="monster_roar":roars+=1)
	order("road",Vector2i(4,7));order("power_station",Vector2i(4,6));order("energy_fence",Vector2i(5,7))
	assert(g.sim.structures[Vector2i(5,7)].powered)
	# Real observer provides normal helmet light in the den corridor.
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.ground_command.emit(Vector2i(13,7))
	assert(until(func():return g.sim.workers[0].cell==Vector2i(13,7),10.))
	assert(g.sim.monsters[0].warning>1.35)
	g.world.render(g.sim,.05)
	var m:Node3D=g.world._monster_models[0]
	assert(m.get_meta("den_curl")>.99 and m.get_node("Body").position.y<.34 and not m.get_node("Body/Head/RedEye1").visible)
	await shot("resting",den)
	assert(until(func():return g.sim.monsters[0].warning<=.73,15.))
	assert(g.sim.monsters[0].state=="warning" and g.sim.monsters[0].pos==Vector2(den))
	m=g.world._monster_models[0]
	var curl:float=m.get_meta("den_curl")
	assert(curl>.25 and curl<.75 and roars==0)
	var body:Node3D=m.get_node("Body")
	var at:=body.transform
	g._open_pause_menu()
	for i in 5:g.world.render(g.sim,.1)
	assert(body.transform==at)
	g._close_pause_menu()
	await shot("waking",den)
	g.hud.save_requested.emit();assert(Save.read_slot().state.monsters[0].state=="warning")
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	g.world.render(g.sim,.05)
	m=g.world._monster_models[0]
	assert(is_equal_approx(m.get_meta("den_curl"),curl) and roars==0)
	assert(until(func():return g.sim.monsters[0].state=="roaming",2.))
	assert(roars==1 and m.get_meta("den_curl")==0. and m.get_node("Body/Head/RedEye1").visible)
	assert(until(func():return g.sim.monsters[0].pos.distance_to(Vector2(den))>.30,2.))
	await shot("active",den)
	assert(until(func():return g.sim.monsters[0].state=="retreating" and g.sim.monsters[0].pos.distance_to(Vector2(den))<.55,35.))
	assert(g.sim.monsters[0].repelled and not g.sim.finished and m.get_meta("den_curl")>.20)
	await shot("retreat",den)
	assert(until(func():return g.sim.finished,3.) and g.sim.monsters_repelled==1)
	assert(not g.world._monster_models.has(0) and g.sim.cells==geometry)
	print("DEN_ANIMATION_OK curl=",curl," single roar; real repelled retreat and successful tutorial, no terrain change")
	quit()
func order(action:String,cell:Vector2i):
	g.hud.select_mode(action);g.world.tile_pressed.emit(cell)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog();g.world.render(g.sim,.05)
	return check.call()
func shot(label:String,den:Vector2i):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var center:=Vector3(den.x,.40,den.y)
	g.world.cam.position=center+Vector3(-3.1,4.7,.06);g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)

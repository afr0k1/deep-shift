extends SceneTree
# Original UNCURL/Wake_up activity, authored actual molten den presentation.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const DEN:=Vector2i(6,8)
var g
var roars:=0
var warnings:=[]
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m17");g.set_process(false)
	assert(g.sim.monsters.is_empty() and g.sim.cells[DEN]=="lava")
	act("power_station",Vector2i(3,7));act("energy_fence",Vector2i(4,8))
	assert(g.sim.structures[Vector2i(4,8)].powered)
	g.sim.creature_audio_event.connect(func(cue,_cell):if cue=="monster_roar":roars+=1)
	for cell in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2)]:act("dig",cell)
	assert(until(func():return g.sim.stock_lava_ambushes[0].triggered,70.,false))
	assert(g.sim.crystals==10 and g.sim.monsters.size()==1 and g.sim.monsters[0].den==DEN and g.sim.monsters[0].warning>2.4)
	g.world.render(g.sim,.05)
	var m:Node3D=g.world._monster_models[0]
	var body:Node3D=m.get_node("Body")
	assert(m.visible and m.get_meta("lava_den_curl")>.99 and body.position.y<.10 and not m.get_node("Body/Head/LavaEye1").visible)
	await shot("resting")
	var geometry:Dictionary=g.sim.cells.duplicate()
	assert(until(func():return g.sim.monsters[0].warning<=.73,3.,true))
	assert(g.sim.monsters[0].state=="warning" and g.sim.monsters[0].pos==Vector2(DEN) and roars==0)
	var curl:float=m.get_meta("lava_den_curl")
	assert(curl>.25 and curl<.75 and body.position.y>.22)
	var spray:Node3D=m.get_node("LavaDenSpray")
	assert(spray.visible and spray.get_children().any(func(n):return n.visible))
	var at:=body.transform
	var drops:=[]
	for d in spray.get_children():drops.append([d.visible,d.transform])
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(body.transform==at)
	for i in spray.get_child_count():assert(drops[i]==[spray.get_child(i).visible,spray.get_child(i).transform])
	g._close_pause_menu()
	await shot("emerging")
	g.hud.save_requested.emit();assert(Save.read_slot().version==Save.LAVA_LAUGHTER_MEAL_VERSION)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	g.world.render(g.sim,.05)
	m=g.world._monster_models[0];body=m.get_node("Body")
	assert(is_equal_approx(m.get_meta("lava_den_curl"),curl) and roars==0)
	spray=m.get_node("LavaDenSpray")
	assert(spray.visible)
	# Visible drops have identical geometry and active phase after Continue.
	for i in spray.get_child_count():
		assert(drops[i][0]==spray.get_child(i).visible)
		if spray.get_child(i).visible:assert(drops[i][1].is_equal_approx(spray.get_child(i).transform))
	assert(until(func():return g.sim.monsters[0].state=="roaming",2.,true))
	assert(m.get_meta("lava_den_curl")==0. and m.get_node("Body/Head/LavaEye1").visible and not spray.visible and roars==1)
	assert(until(func():return g.sim.monsters[0].pos.distance_to(Vector2(DEN))>.30,3.,true))
	await shot("active")
	assert(until(func():return g.sim.monsters[0].state=="retreating" and g.sim.monsters[0].pos.distance_to(Vector2(DEN))<.32,25.,true))
	assert(g.sim.monsters[0].repelled and m.get_meta("lava_den_curl")>.45 and not spray.visible)
	await shot("retreat")
	assert(until(func():return g.sim.monsters_repelled==1,3.,true) and g.sim.monsters[0].state=="gone")
	assert(not g.world._monster_models.has(0) and g.sim.cells[DEN]=="lava" and g.sim.cells==geometry and g.sim.crystals==10 and roars==1)
	print("LAVA_DEN_OK real 10-stock wave, molten pose + spray, stable pause/Continue, one roar, real fence and return")
	quit()
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float,draw:bool)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
		if draw:g.world.render(g.sim,.05)
	return check.call()
func shot(label:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var center:=Vector3(DEN.x,.40,DEN.y)
	g.world.cam.position=center+Vector3(-3.2,4.4,.15);g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)

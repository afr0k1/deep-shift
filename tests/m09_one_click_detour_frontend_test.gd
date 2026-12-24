extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const DEBRIS:=Vector2i(7,13)
const CLEAN:=Vector2i(6,14)
const FINISH:=Vector2i(7,14)
func _initialize():call_deferred("go")
func order(g,c:Vector2i):
	g.hud.select_mode("dig");g.world.miner_pressed.emit(0);g.world.ground_command.emit(c)
func capture(g,which:String):
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():return
	var focus:=Vector3(6.7,.0,13.43)
	g.world.cam.position=focus+Vector3(-1.6,3.8,3.6);g.world.cam.look_at(focus);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]+"/"+which+".png")
func go():
	root.size=Vector2i(1280,720)
	var g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m09")
	for i in 1200:
		g._process(1./60.)
		if g.sim.rubble_depth.get(DEBRIS,0)==3:break
	assert(g.sim.rubble_depth.get(DEBRIS,0)==3)
	var start:=Vector2i(6,13)
	order(g,start)
	for i in 2000:
		g._process(1./60.)
		if g.sim.workers[0].cell==start and g.sim.workers[0].state=="idle":break
	assert(g.sim.workers[0].cell==start and g.sim.revealed.has(CLEAN) and g.sim.revealed.has(FINISH))
	var stock:=[g.sim.ore,g.sim.crystals]
	order(g,FINISH)
	var path:Array=g.sim.workers[0].path.duplicate()
	var n:=0
	while n<450:
		g._process(1./60.);n+=1
		if n==105:await capture(g,"mid")
		if g.sim.workers[0].cell==FINISH and g.sim.workers[0].state=="idle":break
	print("M09_ONE_CLICK_ROUTE path=",path," elapsed=",n/60.," depth=",g.sim.rubble_depth[DEBRIS])
	assert(g.sim.workers[0].cell==FINISH and g.sim.rubble_depth[DEBRIS]==3 and [g.sim.ore,g.sim.crystals]==stock)
	assert(path==[CLEAN,FINISH] and n>=180 and n<=200)
	# If the dirt-covered tile is the actual player destination, it is still reachable.
	order(g,DEBRIS)
	for i in 550:
		g._process(1./60.)
		if g.sim.workers[0].cell==DEBRIS and g.sim.workers[0].state=="idle":break
	assert(g.sim.workers[0].cell==DEBRIS)
	print("M09_TERRAIN_ROUTE_OK real natural fall, walk without waypoints, explicit debris destination still reachable")
	g.queue_free();await process_frame;await process_frame
	quit()

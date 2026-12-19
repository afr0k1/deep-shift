extends SceneTree
const Game:=preload("res://game/main.tscn")
const SITE:=Vector2i(1,3)
const ROAD:=Vector2i(1,4)
var game:Node

func _initialize()->void:call_deferred("_test")
func _test()->void:
	game=Game.instantiate();root.add_child(game);await process_frame
	root.size=Vector2i(1280,720)
	game.set_process(false);game.completed=["m01"];game.menu.mission_selected.emit("m02")
	game.sim.set_site_barriers(false)
	act("upgrade",game.sim.base);act("road",ROAD)
	assert(until(func():return game.sim.roads.get(ROAD,false),1300))
	act("teleport_pad",SITE);game.construction.render(game.sim)
	assert(game.sim.construction_sites.has(SITE))
	var rail:Node3D=first_rail()
	assert(is_equal_approx(width(rail),.20))
	var quote:Vector2i=Vector2i(game.sim.ore,game.sim.crystals)
	advance(8)
	var current:=width(rail)
	assert(current>.20 and current<.64)
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.construction.render(game.sim)
	assert(is_equal_approx(width(rail),current))
	game.world.animation_paused=false
	advance(20)
	assert(is_equal_approx(width(rail),.64) and game.sim.construction_sites[SITE].delivered==0)
	assert(quote==Vector2i(game.sim.ore,game.sim.crystals),"visual deployment must not charge stock")
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(is_equal_approx(width(first_rail()),.64),"loaded foundations should not replay erection")
	if DisplayServer.get_name()!="headless":
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		var center:=Vector3(SITE.x,.42,SITE.y)
		game.world.cam.position=center+Vector3(1.7,2.1,2.3);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	act("teleport_pad",SITE);game.construction.render(game.sim)
	assert(not game.sim.construction_sites.has(SITE) and not game.construction._barrier_time.has(SITE) and not game.construction._retiring_barriers.has(SITE))
	game.sim.set_site_barriers(false)
	act("teleport_pad",SITE);game.construction.render(game.sim)
	assert(is_equal_approx(width(first_rail()),.20))
	assert(until(func():return game.sim.structures.has(SITE),2700))
	assert(not game.construction._barrier_time.has(SITE) and not game.construction._nodes.has(SITE))
	assert(game.construction._retiring_barriers.has(SITE),"only completed sites retract")
	var parts:Array=game.construction._retiring_barriers[SITE].rails
	assert(parts.size()==2)
	var retire_rail:Node3D=parts[0].node
	var span:=width(retire_rail)
	advance(7)
	assert(width(retire_rail)<span and width(retire_rail)>.20)
	var smallest:=INF
	for i in game.sim.workers.size():
		var w:Dictionary=game.sim.workers[i]
		if w.cell==SITE and w.vehicle.is_empty():
			var pos:Vector3=game.world.miners[i].position
			var distance:=Vector2(pos.x,pos.z).distance_to(Vector2(SITE))
			smallest=minf(smallest,distance)
			assert(distance>.65,"the arriving slab cannot pass through a builder's visible body")
	assert(smallest<INF,"the real builder still shares that gameplay tile")
	print("PAD_CREW_CLEARANCE_OK render distance ",smallest," tiles; sim task cell unchanged")
	var held:=retire_rail.global_transform
	game.construction.render(game.sim)
	assert(retire_rail.global_transform.is_equal_approx(held))
	if DisplayServer.get_name()!="headless":
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		var center:=Vector3(SITE.x,.53,SITE.y)
		game.world.cam.position=center+Vector3(1.7,2.1,2.3);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-Retract.png")==OK)
	advance(14)
	assert(not game.construction._retiring_barriers.has(SITE))
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.structures.has(SITE) and not game.construction._retiring_barriers.has(SITE))
	print("SITE_BARRIER_RETIRE_OK real build shrinks, fades and cleans up; no replay")
	print("SITE_BARRIER_OK contract .20 to .64 tile, clock pause, save, cancel and real completion; no pricing changes")
	quit()
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
func first_rail()->Node3D:return game.construction._nodes[SITE].get_node("BarrierLeft")
func width(rail:Node3D)->float:return rail.get_node("YellowPost").position.z-rail.get_node("RedPost").position.z
func advance(n:int)->void:
	for i in n:
		game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.);game.construction.render(game.sim);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		advance(1)
	return check.call()

extends SceneTree
const Game=preload("res://game/main.tscn")
const SITE=Vector2i(1,3)
var game:Node

func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	game=Game.instantiate();root.add_child(game)
	await process_frame
	root.size=Vector2i(1280,720)
	game.set_process(false)
	game.completed=["m01"];game.menu.mission_selected.emit("m02")
	act("upgrade",game.sim.base)
	var road:=Vector2i(1,4)
	act("road",road)
	assert(until(func():return game.sim.roads.get(road,false),900),"road actually built")
	# Let the previous road completion pulse finish at native display speed.
	await create_timer(.48).timeout
	act("teleport_pad",SITE)
	assert(game.sim.construction_sites.has(SITE))
	game.world.render(game.sim,.033)
	assert(game.world._prior_assembly_sites.has(SITE) and not game.world._assembly_jobs.has(SITE))
	assert(until(func():return game.sim.structures.has(SITE),3200),"all materials delivered")
	assert(game.world._assembly_jobs.has(SITE),"real completion triggers installation")
	var job:Dictionary=game.world._assembly_jobs[SITE]
	var was_powered:bool=game.sim.structures[SITE].powered
	var scene:Node3D=job.node
	var model:Node3D=job.model
	var deck:Node3D=scene.find_child("Deck",true,false)
	var foundation:Node3D=scene.find_child("Foundation",true,false)
	var rear:Node3D=scene.find_child("Emitter2",true,false)
	assert(not model.visible and foundation.visible and not rear.visible)
	# At rest every modular mesh occupies the same exact world bounds as the
	# original finished model; no scale change, hidden offsets or new collision.
	game.world.BUILDING_ASSEMBLY.pose(scene,game.world.BUILDING_ASSEMBLY.DURATION)
	var assembled:AABB=game.world._local_mesh_bounds(scene,scene.transform)
	var original:AABB=game.world._local_mesh_bounds(model,model.transform)
	assert(assembled.position.distance_to(original.position)<.001 and assembled.size.distance_to(original.size)<.001)
	game.world.BUILDING_ASSEMBLY.pose(scene,0.)
	var initial:float=foundation.position.y
	advance(8)
	assert(foundation.position.y<initial and deck.visible and not rear.visible)
	advance(14)
	assert(is_zero_approx(foundation.position.y) and is_zero_approx(deck.position.y) and rear.visible and rear.position.y>.1)
	var before:Vector3=rear.position
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(before.is_equal_approx(rear.position))
	game.world.animation_paused=false
	advance(5)
	if DisplayServer.get_name()!="headless":
		game.light_rig.render(game.sim,game.world.terrain_revision())
		game.loose_resources.render(game.sim)
		game.world.focus_cell(SITE,4.2,0.)
		var center:=Vector3(SITE.x,.73,SITE.y)
		game.world.cam.position=center+Vector3(1.9,2.5,2.3);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return not game.world._assembly_jobs.has(SITE),40))
	assert(model.visible and not scene.visible and game.sim.structures[SITE].powered==was_powered)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.structures.has(SITE) and not game.world._assembly_jobs.has(SITE))
	print("PAD_ASSEMBLY_OK actual M02 material delivery, staged physical parts, pause, power and no save replay")
	quit(0)
func advance(n:int)->void:
	for i in n:
		game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.)
		game.construction.render(game.sim);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		advance(1)
	return check.call()
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)

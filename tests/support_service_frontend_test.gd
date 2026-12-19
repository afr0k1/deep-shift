extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const STATION:=Vector2i(2,7)
const PATH:=Vector2i(2,6)
var g
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m16");g.set_process(false)
	var plant:=Vector2i(2,8)
	g.sim.advance(40.);g._update_fog()
	act("power_station",plant);act("dig",plant);g.hud.energy_requested.emit()
	assert(until(func():return g.sim.structures[plant].powered,10.))
	act("support_station",STATION)
	assert(g.sim.structures[STATION].powered)
	act("road",PATH)
	assert(g.sim.roads.get(PATH,false) and g.sim.support_service_facing(STATION)==Vector2i.UP)
	render();g.sim.advance(3.);g._update_fog();render()
	assert(not g.world._assembly_jobs.has(STATION))
	act("dig",STATION);g.world.miner_pressed.emit(0)
	assert(g.hud._food_action.visible and not g.hud._food_action.disabled)
	var stock:=Vector2i(g.sim.ore,g.sim.crystals)
	g.hud._food_action.pressed.emit()
	assert(g.sim.workers[0].target==STATION and g.sim.workers[0].path.back()==PATH)
	assert(until(func():return g.sim.workers[0].progress>=.12,12.))
	assert(g.sim.workers[0].cell==PATH and g.sim.workers[0].state=="feeding")
	render()
	var station:Node3D=g.world.buildings[STATION].node
	var hatch:Node3D=station.get_node("MealHatch_0_-1")
	var tray:Node3D=hatch.get_node("PickupTray")
	var miner:Node3D=g.world.miners[0]
	var meal:Node3D=miner.get_node("Meal")
	assert(hatch.visible and tray.position.z>.57 and is_equal_approx(station.rotation.y,PI))
	assert(meal.global_position.distance_to(tray.to_global(Vector3(0,1.08,0)))<.02)
	var before:=meal.global_transform
	var tray_at:=tray.transform
	g._open_pause_menu()
	for i in 4:g.world.render(g.sim,.1)
	assert(meal.global_transform.is_equal_approx(before) and tray.transform.is_equal_approx(tray_at))
	g._close_pause_menu()
	await capture("tray")
	g.hud.save_requested.emit();assert(Save.read_slot().state.workers[0].progress>=.12)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	render()
	station=g.world.buildings[STATION].node
	hatch=station.get_node("MealHatch_0_-1");tray=hatch.get_node("PickupTray")
	miner=g.world.miners[0];meal=miner.get_node("Meal")
	assert(meal.global_transform.is_equal_approx(before) and tray.transform.is_equal_approx(tray_at))
	assert(until(func():return g.sim.workers[0].progress>.43,1.))
	render()
	assert(meal.global_position.distance_to(tray.to_global(Vector3(0,1.08,0)))>.13)
	await capture("meal")
	assert(until(func():return g.sim.workers[0].nutrition>=.995,2.))
	render()
	assert(not meal.visible and not hatch.visible and Vector2i(g.sim.ore,g.sim.crystals)==stock)
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	render()
	assert(g.world.buildings[STATION].node.get_node("MealHatch_0_-1").visible and g.sim.workers[0].state=="feeding")
	act("dig",STATION);g.hud.structure_power_requested.emit()
	g.sim.advance(.10);g._update_fog();render()
	assert(not g.sim.structures[STATION].powered and g.sim.workers[0].state!="feeding")
	assert(not g.world.miners[0].get_node("Meal").visible and not is_instance_valid(g.world.buildings[STATION].node.get_node_or_null("MealHatch_0_-1")))
	print("SUPPORT_SERVICE_OK powered front preference, one physical meal, pause and Continue through handoff, no phantom meal on lost power")
	quit()
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func render():g.world.render(g.sim,.05);g.hud.render(g.sim)
func capture(label:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var center:=Vector3(STATION.x,.52,STATION.y-.42)
	g.world.cam.position=center+Vector3(3.0,4.0,-2.1)
	g.world.cam.look_at(center);g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim);g.hud.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-"+label+".png"))==OK)

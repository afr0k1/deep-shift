extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const FIRST:=Vector2i(1,4)
const SECOND:=Vector2i(1,5)
var g

func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g.menu.mission_selected.emit("m02");g.set_process(false)
	var stock:int=g.sim.ore
	assert(g.world._road_seats.is_empty())
	act("road",FIRST)
	assert(g.sim.construction_sites.has(FIRST) and not g.sim.roads.has(FIRST))
	refresh()
	assert(not g.world._road_seats.has(FIRST))
	assert(until(func():return g.sim.roads.has(FIRST),36.0))
	refresh()
	var deck:=g.world.roads[FIRST].node as Node3D
	assert(g.world._road_seats.has(FIRST) and deck.position.y>.13)
	assert(g.sim.ore==stock-2 and not g.sim.construction_sites.has(FIRST))
	var start:=deck.transform
	g._open_pause_menu()
	for i in 4:refresh()
	assert(deck.transform.is_equal_approx(start))
	g._close_pause_menu()
	await capture("seating",FIRST,Vector3(2.4,3.8,2.4))
	assert(until(func():return g.sim.elapsed_active_seconds()-float(g.world._road_seats[FIRST]) >= .5,1.0))
	refresh()
	assert(not g.world._road_seats.has(FIRST) and is_zero_approx(deck.position.y) and deck.scale==Vector3.ONE)
	act("road",SECOND)
	assert(until(func():return g.sim.roads.has(SECOND),36.0))
	refresh()
	assert(g.world._road_seats.has(SECOND) and g.world.roads[SECOND].node.position.y>.1)
	assert(not g.world._road_seats.has(FIRST) and is_zero_approx(g.world.roads[FIRST].node.position.y))
	assert(g._save_current_mission())
	g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	refresh()
	assert(g.world.visible and g.sim.roads.has(SECOND) and g.world._road_seats.is_empty())
	assert(is_zero_approx(g.world.roads[SECOND].node.position.y))
	act("road",Vector2i(1,6))
	assert(g.sim.construction_sites.has(Vector2i(1,6)))
	act("road",Vector2i(1,6))
	refresh()
	assert(not g.sim.construction_sites.has(Vector2i(1,6)) and not g.world._road_seats.has(Vector2i(1,6)))

	g.menu.mission_selected.emit("m16")
	var plant:=Vector2i(2,8)
	var road:=Vector2i(2,6)
	act("power_station",plant);act("dig",plant);g.hud.energy_requested.emit()
	assert(until(func():return g.sim.structures[plant].powered,10.))
	act("support_station",Vector2i(2,7))
	act("road",road)
	refresh()
	assert(g.sim.roads.get(road,false) and g.world.roads[road].powered and g.world._road_seats.has(road))
	assert(until(func():return g.sim.elapsed_active_seconds()-float(g.world._road_seats[road])>=.5,1.0))
	refresh()
	assert(g.world.roads[road].powered and not g.world._road_seats.has(road))
	g.sim.advance(3.0);g._update_fog();refresh()
	await capture("powered",road,Vector3(3.0,4.0,-2.1))
	print("POWER_PATH_SEATING_OK actual two-ore deliveries, no replay on Continue, cancel, pause, and immediate powered M16 road")
	quit()

func refresh():
	g.world.render(g.sim,.05);g.construction.render(g.sim);g._sync_structure_inspection();g.hud.render(g.sim)
func act(mode:String,c:Vector2i):g.hud.select_mode(mode);g.world.tile_pressed.emit(c)
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if g.sim.failed:return false
		g.sim.advance(.05);g._update_fog()
	return check.call()
func capture(suffix:String,cell:Vector2i,offset:Vector3):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"):return
	var target:=Vector3(cell.x,.28,cell.y)
	g.world.cam.position=target+offset;g.world.cam.look_at(target)
	g.world.refresh_cutaway()
	g.light_rig.render(g.sim,g.world.terrain_revision());g.loose_resources.render(g.sim)
	await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-"+suffix+".png")==OK)

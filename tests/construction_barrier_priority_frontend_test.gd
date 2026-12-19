extends SceneTree
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
const SITE:=Vector2i(1,3)
const ROAD:=Vector2i(1,4)
var game:Node

func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(800,480)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=["m01"];game.menu.mission_selected.emit("m02")
	var btn:Button=game.hud._barrier_priority_button
	assert(btn.is_visible_in_tree() and btn.button_pressed)
	assert(game.hud._priority.get_global_rect().encloses(btn.get_global_rect()))
	btn.pressed.emit()
	assert(not game.sim.site_barrier_priority_enabled() and not btn.button_pressed)
	act("upgrade",game.sim.base);act("road",ROAD)
	assert(until(func():return game.sim.roads.get(ROAD,false),900),"road delivery must be independent")
	act("teleport_pad",SITE);step(110)
	assert(game.sim.construction_sites[SITE].barriers_placed==0 and game.sim.construction_sites[SITE].delivered==0)
	assert(game.sim.workers.all(func(w):return w.supply_site!=SITE))
	assert(btn.text.contains("‖"))
	btn.pressed.emit()
	assert(until(func():return game.sim.workers.any(func(w):return w.cargo=="barrier"),300))
	btn.pressed.emit()
	assert(game.sim.workers.filter(func(w):return w.cargo=="barrier").size()==1)
	assert(game.sim.workers.all(func(w):return w.state!="supply_pickup" or w.supply_site!=SITE))
	game.hud.save_requested.emit()
	var snap:=Save.read_slot()
	assert(snap.state.resource_priority.barriers_enabled==false and snap.state.workers.any(func(w):return w.cargo=="barrier"))
	var invalid:=snap.duplicate(true);invalid.mission_id="m01"
	assert(not Save.restore(game.sim,invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(not game.sim.site_barrier_priority_enabled() and not btn.button_pressed and btn.is_visible_in_tree())
	assert(until(func():return game.sim.construction_sites[SITE].barriers_placed==1,420))
	step(90)
	assert(game.sim.construction_sites[SITE].barriers_placed==1 and game.sim.construction_sites[SITE].delivered==0 and not game.sim.structures.has(SITE))
	if DisplayServer.get_name()!="headless":
		game.hud.render(game.sim);game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		game.world.focus_cell(SITE,6.0,-.24)
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	btn.pressed.emit()
	assert(until(func():return game.sim.structures.has(SITE),2500))
	assert(game.sim.site_barrier_priority_enabled() and btn.button_pressed)
	print("BARRIER_PRIORITY_OK compact button paused new trips; existing worker delivered; valid save; resumed actual pad")
	quit()
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05);game._update_fog()
	game.world.render(game.sim,.05);game.construction.render(game.sim);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		game.sim.advance(.05);game._update_fog()
	game.world.render(game.sim,.05);game.construction.render(game.sim);game.hud.render(game.sim)
	return check.call()

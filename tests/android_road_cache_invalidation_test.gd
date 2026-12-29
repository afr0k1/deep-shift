extends SceneTree
# Same-tick fixture mutations test the presentation cache boundary. Real
# road removal and cold reconstruction are tested separately in M21.
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
func _initialize()->void:call_deferred("_test")
func state(world)->Dictionary:
	var out:Dictionary={}
	for c in world.roads:out[c]=[world.roads[c].powered,world.roads[c].links]
	return out
func compare(game,label:String)->void:
	var world=game.world
	world.render(game.sim,0.)
	var cached:=state(world)
	world._touch_road_cache_enabled=false
	world.render(game.sim,0.)
	var uncached:=state(world)
	assert(cached==uncached,label+" cached road geometry differs")
	world._touch_road_cache_enabled=true
	print("ROAD_CACHE_EQ ",label," entries=",cached.size()," passes=",world.touch_road_geometry_passes)
func _test()->void:
	var game:=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.menu._continue_button.pressed.emit();await process_frame
	assert(game.current_id=="m25" and game.sim.elapsed_ticks==4443)
	var before:=Save.capture(game.current_id,game.sim)
	var world=game.world
	var sim=game.sim
	assert(world.touch_enabled and world._touch_road_cache_enabled and not world.roads.is_empty())
	var passes:int=world.touch_road_geometry_passes
	for n in 10:world.render(sim,0.)
	assert(world.touch_road_geometry_passes==passes)
	compare(game,"idle")
	var cell:Vector2i=world.roads.keys()[0]
	var old:bool=sim.roads[cell]
	sim.roads[cell]=not old
	compare(game,"same tick power")
	assert(world.roads[cell].powered==not old)
	sim.roads[cell]=old
	compare(game,"power restored")
	var building:Vector2i=sim.structures.keys()[0]
	var record:Dictionary=sim.structures[building].duplicate(true)
	sim.structures[building]["cache_qa_marker"]=true
	passes=world.touch_road_geometry_passes
	compare(game,"nested record changed same tick")
	assert(world.touch_road_geometry_passes>passes)
	sim.structures[building]=record
	compare(game,"record restored")
	if sim.fog_enabled:
		assert(sim.revealed.has(cell))
		var reveal:Variant=sim.revealed[cell]
		sim.revealed.erase(cell)
		compare(game,"fog changed")
		assert(not world.roads.has(cell))
		sim.revealed[cell]=reveal
		compare(game,"fog restored")
		assert(world.roads.has(cell))
	sim.roads.erase(cell)
	compare(game,"temporal road removal")
	assert(not world.roads.has(cell))
	sim.roads[cell]=old
	compare(game,"road restored")
	assert(world.roads.has(cell))
	assert(Save.capture(game.current_id,game.sim)==before)
	print("ANDROID_ROAD_CACHE_INVALIDATION_OK unchanged fixture final simulation")
	quit()

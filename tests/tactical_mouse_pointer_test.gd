extends "support/screen_player.gd"
func motion(p:Vector2):
	var e:=InputEventMouseMotion.new();e.position=p;root.push_input(e,true);g._process(0.)
func secondary(p:Vector2):
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=pressed;root.push_input(e,true)
func visible_point(kind:String):
	for c in g.sim.revealed:
		if g.sim.cells[c]!=kind:continue
		if kind=="floor":
			var src:Vector2i=g.sim.workers[0].cell
			var route=g.sim._route(src,c,false,false,false,true)
			if route==null or route.size()<2 or g.sim.structures.has(c):continue
		var p:=screen_cell(c)
		if p.is_finite() and not g.hud.blocks_crew_pointer(p):return [c,p]
	return []
func unit_point(i:int)->Vector2:
	for lift in [.4,.25,.5,.6]:
		var at:Vector2=g.world.cam.unproject_position(g.world.miners[i].global_position+Vector3.UP*lift)
		g.world._pick(at)
		if g.world._pick_miner(at,g.world._pick_distance_sq)==i:return at
	return Vector2.INF
func go():
	var compact:bool="--compact" in OS.get_cmdline_user_args()
	root.size=Vector2i(800,480) if compact else Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);g.set_process(false);g._process(0.)
	var w=g.world;var tip:Label=w._field_tip
	var c:=Vector2i(4,4);var at:=screen_cell(c);assert(at.is_finite())
	motion(at)
	if "--os" in OS.get_cmdline_user_args():
		var absolute:=Vector2i(at)+DisplayServer.window_get_position()
		var result:=OS.execute("python3",PackedStringArray([ProjectSettings.globalize_path("res://tests/support/x11_pointer_smoke.py"),str(absolute.x),str(absolute.y)]))
		assert(result==0)
		for frame_i in 4:await process_frame
		assert(g.sim.queued.has(c),"Actual X11 click failed to queue wall")
		input_click(at);g._process(0.);assert(not g.sim.queued.has(c))
	assert(tip.visible and tip.text.contains("Назначить бурение") and tip.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	await shot("wall")
	# The visible surface of an unknown cell is just fog. Even a direct hint
	# query for real rock behind it must not identify a hidden material.
	var hidden:=Vector2i(15,2);assert(not g.sim.revealed.has(hidden))
	var known_before=g.sim.revealed.duplicate()
	w._sync_field_tip(hidden);assert(not tip.visible and known_before==g.sim.revealed)
	motion(at);assert(tip.visible)
	var cached_start:=Time.get_ticks_usec()
	for i in 2000:w._sync_field_tip(c)
	var cached_us:float=(Time.get_ticks_usec()-cached_start)/2000.
	var start:=Time.get_ticks_usec()
	for i in 500:
		w._tip_due=0;w._sync_field_tip(c)
	var full_us:float=(Time.get_ticks_usec()-start)/500.
	input_click(at);g._process(0.);assert(g.sim.queued.has(c) and tip.text.contains("Отменить"))
	input_click(at);g._process(0.);assert(not g.sim.queued.has(c))
	var miner:=unit_point(0);assert(miner.is_finite());motion(miner);assert(tip.visible and tip.text.contains("Шахтёр"))
	input_click(miner);g._process(0.);assert(g._selected_miner==0)
	var floor_point:Array=visible_point("floor");assert(not floor_point.is_empty());motion(floor_point[1]);assert(tip.visible and tip.text.contains("ПКМ"))
	secondary(floor_point[1]);g._process(0.);assert(g.sim.workers[0].state=="direct_move")
	var previous=[g.sim.workers[0].target,g.sim.workers[0].path.duplicate()];assert(not previous[1].is_empty())
	var lava:Array=visible_point("lava");assert(not lava.is_empty());motion(lava[1]);assert(tip.visible and tip.text=="Пешком нельзя")
	secondary(lava[1]);g._process(0.);assert(previous==[g.sim.workers[0].target,g.sim.workers[0].path] and g.sim.workers[0].state=="direct_move")
	await shot("blocked")
	clock_until("previous order reaches original destination",func():return g.sim.workers[0].cell==floor_point[0] and g.sim.workers[0].state=="idle",55.)
	var old:Transform3D=w.cam.global_transform;key(KEY_Q);g._process(0.);assert(w.cam.global_transform!=old)
	if tip.visible:assert(w._tip_cell==w._pick(w.last_mouse))
	var solid:Array=visible_point("solid_rock");assert(not solid.is_empty());motion(solid[1]);assert(tip.visible and tip.text=="Непробиваемая порода")
	motion(Vector2(170,12));assert(not tip.visible)
	motion(g.hud._menu.get_global_rect().get_center());assert(not tip.visible)
	var again:=screen_cell(c)
	if again.is_finite():motion(again)
	key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible and not tip.visible)
	print("TACTICAL_POINTER_OK size=",root.size," cached_us=",cached_us," full_us=",full_us," previous_order=",previous," gpu=",DisplayServer.get_name())
	g.queue_free();await process_frame;await process_frame;quit()

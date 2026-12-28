extends "res://tests/support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const WALL:=Vector2i(6,6)
const CEILING:=Vector2i(6,7)
func step():
	g._process(1./30.);frame+=1
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(4,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g._process(0.);var s=g.sim;assert(g.current_id=="m05")
	var old:bool="old" in a;assert(s.resource_priority.get("observed_brace_route",false)==not old)
	if "fresh" in a:
		clock_until("hold decision until dust warning, no change to danger clock",func():return s.elapsed_ticks==120,8.)
		assert(s.ceiling_hazards[CEILING].warning and not s.ceiling_hazards[CEILING].done and not s.rubble_depth.has(CEILING))
		g.world.focus_cell(WALL,8.,-.7);g.world.render(s,0.);cell(WALL,KEY_H)
		var who:int=s.workers.find_custom(func(k):return k.target==WALL and k.state=="reinforcing")
		assert(who>=0);var w:Dictionary=s.workers[who]
		print("M05_PLANNED_BRACE actor=",who," start=",w.cell," path=",w.path)
		assert(w.path.has(CEILING))
		clock_until("mid-edge while original straight corridor is clear",func():return s.elapsed_ticks==205,8.)
		assert(w.state=="reinforcing" and w.path.has(CEILING) and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)) and not s.rubble_depth.has(CEILING))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m05" and slot.state.elapsed_ticks==205 and slot.state.workers[who].path==w.path)
		print("M05_OBSERVED_BRACE_F5_OK old=",old," worker=",who," pos=",w.pos," straight=",w.path," no pre-emptive reroute while dust only");quit();return
	assert(s.elapsed_ticks==205 and not s.rubble_depth.has(CEILING))
	var who:int=s.workers.find_custom(func(k):return k.state=="reinforcing" and k.target==WALL);assert(who>=0)
	var w:Dictionary=s.workers[who];var before:Array=w.path.duplicate();assert(CEILING in before)
	while s.elapsed_ticks<209:step()
	key(KEY_SPACE);var p:Vector2=w.pos;var next:Vector2i=w.path.front()
	for n in 12:step()
	assert(g.paused and w.pos==p and w.path==before and not s.rubble_depth.has(CEILING));key(KEY_SPACE)
	clock_until("actual two-layer ceiling failure",func():return s.ceiling_hazards[CEILING].done,1.)
	assert(s.elapsed_ticks==210 and s.rubble_depth[CEILING]==2 and w.target==WALL and w.state=="reinforcing" and w.path.front()==next and Vector2(w.pos).distance_to(p)<.04)
	var after:Array=w.path.duplicate()
	if old:assert(after==before and after.has(CEILING))
	else:assert(after!=before and not after.has(CEILING))
	var visited:Array=[];var last:Vector2i=w.cell
	while not s.reinforced_walls.has(WALL) and s.elapsed_ticks<550:
		step()
		if w.cell!=last:visited.append(w.cell);last=w.cell
	assert(s.reinforced_walls.has(WALL) and s.rubble_depth[CEILING]==2)
	assert((CEILING in visited)==old)
	print("M05_OBSERVED_BRACE_ROUTE_OK old=",old," actor=",who," origin=",p," segment=",next," before=",before," after=",after," visited=",visited," brace_tick=",s.elapsed_ticks," same actual ceiling=210");quit()

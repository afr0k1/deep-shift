extends "res://tests/campaign_field_belt_frontend_test.gd"

const DEBRIS:=Vector2i(7,13)
const SLOPE:=Vector2i(8,12)
const FROM:=Vector2i(6,13)

func walk_to(i:int,c:Vector2i):
	assert(select_worker(i))
	var pt:=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT;e.position=pt;e.pressed=pressed
		root.push_input(e,true)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "m05" in args:
		const WALL:=Vector2i(6,6)
		const RUBBLE:=Vector2i(5,6)
		if "prepare" in args:
			assert(Campaign.entry("m05",g.completed).unlocked)
			await launch_row(4);g.set_process(false);g._process(0.)
			clock_until("all three natural wall falls",func():return g.sim.rubble_depth.get(RUBBLE)==3,50.)
			walk_to(0,Vector2i(4,6))
			clock_until("west worker in place",func():return g.sim.workers[0].cell==Vector2i(4,6) and g.sim.workers[0].state=="idle",20.)
			walk_to(1,Vector2i(6,3))
			clock_until("north worker in place",func():return g.sim.workers[1].cell==Vector2i(6,3) and g.sim.workers[1].state=="idle",30.)
			key(KEY_F5);assert(Save.read_slot().state.workers[1].cell==Vector2i(6,3))
			print("M05_BRACE_APPROACH_SAVED")
			quit();return
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false);g._process(0.)
		assert(g.current_id=="m05" and g.sim.rubble_depth[RUBBLE]==3 and g.sim.rubble_depth[Vector2i(6,7)]==2)
		var start:int=g.sim.elapsed_ticks
		cell(WALL,KEY_H)
		var i:int=g.sim.workers.find_custom(func(w):return w.state=="reinforcing" and w.target==WALL)
		assert(i>=0)
		var path:Array=g.sim.workers[i].path.duplicate()
		clock_until("brace after physical debris and ceiling",func():return g.sim.reinforced_walls.has(WALL),15.)
		print("M05_BRACE_APPROACH_RESULT worker=",i," path=",path," completion_ticks=",g.sim.elapsed_ticks-start)
		assert(i==(0 if "old" in args else 1))
		assert((RUBBLE in path) if "old" in args else path==[Vector2i(6,4),Vector2i(6,5)])
		assert(g.sim.rubble_depth[RUBBLE]==3 and g.sim.rubble_depth[Vector2i(6,7)]==2)
		print("M05_BRACE_APPROACH_VERIFIED")
		quit();return
	if "prepare" in args:
		assert(Campaign.entry("m09",g.completed).unlocked)
		await launch_row(8);g.set_process(false);g._process(0.)
		clock_until("natural three-layer ice rubble",func():return g.sim.rubble_depth.get(DEBRIS)==3,16.)
		walk_to(0,FROM)
		clock_until("ordinary foot order to staging cell",func():return g.sim.workers[0].cell==FROM and g.sim.workers[0].state=="idle",16.)
		key(KEY_F5)
		assert(Save.read_slot().state.workers[0].cell==FROM)
		print("M09_BRACE_APPROACH_SAVED real three-layer fall; direct move and F5")
		quit();return
	assert("measure" in args or "old" in args or "mid-save" in args or "mid-read" in args)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m09" and g.sim.workers[0].cell==FROM and g.sim.rubble_depth[DEBRIS]==3)
	if "mid-read" in args:
		var w:Dictionary=g.sim.workers[0]
		assert(w.state=="reinforcing" and w.target==SLOPE and w.path==[Vector2i(6,12),Vector2i(7,12)])
		assert(w.pos.distance_to(Vector2(FROM))>0.01)
		var start:int=g.sim.elapsed_ticks
		clock_until("in-flight cold brace reaches wall",func():return g.sim.reinforced_walls.has(SLOPE),8.)
		assert(g.sim.elapsed_ticks-start==99 and g.sim.rubble_depth[DEBRIS]==3 and g.sim.pending_wall_braces().is_empty())
		print("M09_BRACE_COLD_APPROACH_OK mid-edge persists; 6 + 99 = 105 ticks")
		quit();return
	var before:Array=[g.sim.ore,g.sim.crystals,g.sim.revealed.duplicate()]
	var start:int=g.sim.elapsed_ticks
	cell(SLOPE,KEY_H)
	var w:Dictionary=g.sim.workers[0]
	assert(w.state=="reinforcing" and w.target==SLOPE)
	var path:Array=w.path.duplicate()
	if "mid-save" in args:
		while g.sim.elapsed_ticks-start<6:g._process(1./30.)
		assert(g.sim.elapsed_ticks-start==6 and w.cell==FROM and w.pos.distance_to(Vector2(FROM))>0.01)
		key(KEY_F5);assert(Save.read_slot().state.workers[0].path==path)
		print("M09_BRACE_INFLIGHT_SAVED six real ticks, no cell skipped")
		quit();return
	clock_until("reinforce the actual collapsed wall",func():return g.sim.reinforced_walls.has(SLOPE),13.)
	var used:int=g.sim.elapsed_ticks-start
	assert(g.sim.rubble_depth[DEBRIS]==3 and before==[g.sim.ore,g.sim.crystals,g.sim.revealed])
	print("M09_BRACE_APPROACH_RESULT path=",path," completion_ticks=",used)
	if "old" in args:assert(DEBRIS in path)
	else:assert(path==[Vector2i(6,12),Vector2i(7,12)] and DEBRIS not in path)
	print("M09_BRACE_APPROACH_VERIFIED")
	quit()

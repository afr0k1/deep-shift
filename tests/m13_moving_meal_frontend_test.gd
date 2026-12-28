extends "res://tests/m13_group_meal_frontend_test.gd"
const N:=4
const WEST:=Vector2i(3,8)
const EAST:=Vector2i(8,9)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(12,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[N]
	if "fresh" in a:
		await no_auto();cell(PLANT,KEY_3);cell(AIR,KEY_5);assert(s.structures[AIR].powered)
		await real_move(N,WEST);for n in 180:g._process(1./30.)
		assert(w.nutrition<.98);key(KEY_F5);assert(Save.read_slot().state.workers[N]==w)
		print("M13_MEAL_READY_WALKER_F5 ",w.cell," food=",w.nutrition);quit();return
	if "dark" in a:
		var old:=Save.read_slot();assert(w==old.state.workers[N] and w.state=="feeding" and Vector2(w.pos)!=Vector2(w.cell))
		var next:Vector2i=w.path.front();var before:Vector2=w.pos
		cell(AIR,KEY_1);await process_frame
		assert(g.hud._power_action.is_visible_in_tree() and not g.hud._power_action.disabled)
		input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not s.structures[AIR].powered and w.pos==before);var tick:int=s.elapsed_ticks
		clock_until("worker notices real loss of power",func():return s.elapsed_ticks==tick+1,1.)
		print("LOST_CANTEEN_POWER ",a," before=",before," after=",w.pos," state=",w.state," edge=",next)
		if "old" in a:assert(w.state=="idle" and w.pos==Vector2(w.cell) and before!=w.pos);quit();return
		assert(w.state=="direct_move" and w.target==next and w.path==[next] and w.pos==before and w.progress==0.)
		key(KEY_F5);assert(Save.read_slot().state.workers[N]==w and not Save.read_slot().state.structures[AIR].powered)
		print("M13_NO_POWER_WALK_OUT_F5 ",a);quit();return
	if "stopped" in a:
		var old:=Save.read_slot();assert(w==old.state.workers[N] and w.state=="direct_move" and not s.structures[AIR].powered)
		var food:float=w.nutrition;var target:Vector2i=w.target
		clock_until("finish just the occupied part of the last step",func():return w.state=="idle",2.)
		assert(w.cell==target and w.pos==Vector2(target) and w.nutrition<=food and w.progress==0.)
		print("M13_DARK_STATION_NO_FOOD_COLD ",a," stopped=",w.cell," food=",w.nutrition);quit();return
	if "eat" in a:
		var old:=Save.read_slot();assert(w==old.state.workers[N] and w.state=="feeding" and Vector2(w.pos)!=Vector2(w.cell))
		var t:int=s.elapsed_ticks;key(KEY_SPACE);for n in 60:g._process(1./30.)
		assert(s.elapsed_ticks==t and old.state.workers[N]==w);key(KEY_SPACE)
		clock_until("named walker physically reaches the Support Station serving tile",func():return w.progress>0.,30.)
		assert(w.cell==Vector2i(3,7) and w.nutrition<.98)
		clock_until("named walker completes actual meal",func():return w.state=="idle" and w.nutrition>.995,3.)
		print("M13_UNBROKEN_WALK_COLD_MEAL_OK ",a," serving tile ",w.cell," food=",w.nutrition);quit();return
	assert(w.state=="idle" and w.cell==WEST)
	if "auto" in a:
		var eligible:int=s.elapsed_ticks+ceili((w.nutrition-.18)*s.food_seconds/s.STEP)
		var due:=ceili(eligible/30.)*30;var prior:int=s.elapsed_ticks
		clock_until("natural hunger just before regular meal check",func():return s.elapsed_ticks==due-5,240.)
		assert(w.state=="idle" and w.nutrition<.183 and s.structures[AIR].powered)
		await start_move(N,EAST)
		clock_until("natural last walking tick before meal",func():return s.elapsed_ticks==due-1,2.)
		assert(w.state=="direct_move" and Vector2(w.pos).distance_to(Vector2(w.cell))>.30)
		var last:Vector2=w.pos;var start:Vector2i=w.cell;var locomotion:Array=[]
		s.pedestrian_route_motion.connect(func(who,from,to):
			if who==N:locomotion.append([from,to]))
		clock_until("automatically redirected on the next nutrition tick",func():return s.elapsed_ticks==due,2.)
		assert(w.state=="feeding" and w.target==AIR and w.progress==0. and w.nutrition<=.18)
		print("M13_AUTO_MEAL_EDGE ",start," before=",last," motion=",locomotion," due=",due," waited=",due-prior," food=",w.nutrition)
		assert(locomotion.size()==1 and locomotion[0][0]==last and locomotion[0][1]==w.pos and last.distance_to(w.pos)<.12 and w.pos!=Vector2(w.cell))
		key(KEY_F5);assert(Save.read_slot().state.workers[N]==w)
		print("M13_HUNGER_AUTO_MEAL_NO_SNAP_OK");quit();return
	var home:bool="toward" in a
	if home:await real_move(N,EAST)
	await start_move(N,WEST if home else EAST)
	clock_until("fractional position on second walking segment",func():return w.cell!=(EAST if home else WEST) and w.pos.distance_to(Vector2(w.cell))>.30 and w.pos.distance_to(Vector2(w.cell))<.80,12.)
	var before:Vector2=w.pos;var start:Vector2i=w.cell;var head:Vector2i=w.path.front();var food:float=w.nutrition
	var bank:=[s.crystals,s.ore,s.delivered_crystals];var tick:int=s.elapsed_ticks
	choose_food(N);var b:Button=g.hud._food_action;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	print("MOVING_MEAL_CLICK ",a," tick=",tick," anchor=",start," old edge=",head," before=",before," after=",w.pos," route=",w.path)
	assert(s.elapsed_ticks==tick and bank==[s.crystals,s.ore,s.delivered_crystals] and w.nutrition==food and w.target==AIR and w.state=="feeding")
	if "baseline" in a:assert(w.pos==Vector2(start) and before.distance_to(w.pos)>.30);quit();return
	assert(w.pos==before and not w.path.is_empty() and w.path.front() in [start,head])
	var next:Vector2=w.path.front()
	for n in 2:g._process(1./30.)
	assert(w.pos.distance_to(next)<before.distance_to(next) and w.pos.distance_to(before)<.30 and w.pos!=Vector2(w.cell) and w.progress==0.)
	key(KEY_F5);assert(Save.read_slot().state.workers[N]==w)
	print("CONTINUOUS_MID_EDGE_MEAL_F5 ",a," actual delta=",w.pos.distance_to(before)," new edge=",next);quit()

extends "res://tests/t01_t03_first_shift_screen.gd"
const Save=preload("res://game/mission_save.gd")
const HOME:=Vector2i(3,1)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await open_training(0)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[0]
	assert(g.current_id=="t01" and s.goal==1)
	if "fresh" in a:
		assert(w.cell==HOME and s.crystals==0 and not s.move_goal_reached)
		select_worker();g._process(0.)
		order_ground(Vector2i(6,2))
		clock_until("worker genuinely partway to first teaching marker",func():return w.pos.distance_to(Vector2(w.cell))>=.25,8.)
		assert(w.cell==HOME and w.path.front()==Vector2i(3,2))
		var pos:Vector2=w.pos;var t:int=s.elapsed_ticks
		order_ground(Vector2i(2,1))
		assert(w.pos==pos and s.elapsed_ticks==t)
		print("T01_TURNBACK_ORDER ",w.cell," pos=",w.pos," path=",w.path," t=",t)
		key(KEY_F5);assert(Save.read_slot().state.workers[0]==w);quit();return
	assert(w.state=="direct_move" and w.target==Vector2i(2,1))
	if "again" in a:
		assert(w.path.front()==HOME)
		var prev:Vector2=w.pos;var start:int=s.elapsed_ticks
		for f in 4:g._process(1./30.);frame+=1
		assert(w.pos.y<prev.y and w.pos.y>1. and w.cell==HOME and s.elapsed_ticks>start)
		select_worker();g._process(0.);prev=w.pos;start=s.elapsed_ticks
		order_ground(Vector2i(6,2));assert(w.pos==prev and s.elapsed_ticks==start and w.path.front()==Vector2i(3,2))
		var saved:Array=w.path.duplicate();key(KEY_SPACE)
		for f in 12:g._process(1./30.)
		assert(w.pos==prev and w.path==saved and g.paused);key(KEY_SPACE)
		clock_until("second reversal still reaches the required marker",func():return s.move_goal_reached,20.)
		assert(not s.finished and s.crystals==0)
		cell(Vector2i(4,1),KEY_1);clock_until("normal single crystal completes movement lesson",func():return s.finished and s.delivered_crystals==1,60.)
		print("T01_REVERSE_TWICE_NO_SNAP_OR_EARLY_CREDIT");quit();return
	var t:int=s.elapsed_ticks;var pos:Vector2=w.pos;var visits:Array=[];var last:Vector2i=w.cell
	var segments:Array=[];s.pedestrian_route_motion.connect(func(i,p,q):if i==0:segments.append([p,q]))
	for f in 700:
		if w.state=="idle":break
		g._process(1./30.);frame+=1
		if w.cell!=last:visits.append(w.cell);last=w.cell
	assert(w.cell==Vector2i(2,1) and w.state=="idle" and s.crystals==0 and not s.move_goal_reached)
	var length:=0.;var prev:Vector2=pos
	for pair:Array in segments:
		var step:Vector2=pair[1]-pair[0]
		assert(pair[0]==prev and ((step.x==0.)!=(step.y==0.)) and step.length()<=.02709)
		length+=step.length();prev=pair[1]
	if "old" in a:
		assert(visits==[Vector2i(3,2),Vector2i(2,2),Vector2i(2,1)] and s.elapsed_ticks-t==102 and absf(length-2.729167)<.0001)
	else:
		assert(visits==[Vector2i(2,1)] and s.elapsed_ticks-t==48 and absf(length-1.270833)<.0001)
	print("T01_TURNBACK_PHYSICAL from=",pos," visited=",visits," ticks=",s.elapsed_ticks-t);quit()
func order_ground(p:Vector2i):
	var at:=screen_cell(p)
	for j in 12:
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(p)
	assert(at.is_finite(),str(p))
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.global_position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	g._process(0.);assert(g.sim.workers[0].target==p)

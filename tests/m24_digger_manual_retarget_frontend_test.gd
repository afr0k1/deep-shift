extends "res://tests/m24_lava_pusher_digger_frontend_test.gd"
# No manually seeded worker or movement. Resume an actual
# paid M24 Digger from #68, issue a real route and save one partial edge.
const START:=Vector2i(25,16)
const NEXT_EDGE:=Vector2i(26,16)
const FURTHER:=Vector2i(28,16)
const ORIGINAL:=Vector2i(29,16)
const CORNER:=Vector2i(25,15)
const WALL_TARGET:=Vector2i(26,15)
var segments:Array=[]
var motions:Array=[]
func native_order(i:int,c:Vector2i):
	pick_actor(i)
	var pt:=screen_cell(c)
	for look in 94:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		var proj:Vector2=g.world.cam.unproject_position(Vector3(c.x,.05,c.y))-Vector2(root.size)*.5
		if absf(proj.x)>225:key(KEY_RIGHT if proj.x>0 else KEY_LEFT)
		elif absf(proj.y)>125:key(KEY_DOWN if proj.y>0 else KEY_UP)
		else:key(KEY_Q)
		g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	var seen:=[false];var cb:=func(c2):seen[0]=c2==c
	g.world.ground_command.connect(cb)
	right_click(pt)
	g.world.ground_command.disconnect(cb)
	assert(seen[0],str([c,pt,g.sim.message]))
func wheel_at(i:int)->Node3D:
	return g.world.fleets[i].find_child("Wheel0",true,false) as Node3D
func accounting(i:int)->Array:
	var s=g.sim;var w:Dictionary=s.workers[i]
	return [s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.piles.duplicate(true),w.cargo,w.cargo_units.duplicate(),w.get("vehicle_paid_crystals"),w.get("driver"),w.get("independent_driver")]
func sample(i:int)->Array:
	var w:Dictionary=g.sim.workers[i];var wheel:=wheel_at(i)
	assert(wheel!=null)
	return [g.sim.elapsed_ticks,w.cell,w.pos,w.path.duplicate(),w.state,w.target,g.world.miners[i].global_position,wheel.rotation.x,g._engine_motion.get(i,1.),w.get("vehicle_paid_crystals"),w.get("driver",false)]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m24");var i:=actual_actor();var w:Dictionary=s.workers[i]
	assert(w.get("vehicle_paid_crystals")==1 and w.get("driver"))
	var args:=OS.get_cmdline_user_args()
	s.vehicle_route_segment.connect(func(j,k,fr,to):if j==i:segments.append([s.elapsed_ticks,k,fr,to]))
	s.vehicle_route_motion.connect(func(j,k):if j==i:motions.append([s.elapsed_ticks,k]))
	if "erosion-reverse" in args:
		assert(s.elapsed_ticks==2839 and w.state=="idle" and w.cell==START and w.pos==Vector2(START))
		assert(s.staged_seam_remaining(SEAM)==0 and s.cells[FACE]=="floor" and s.revealed.has(FACE))
		clock_until("natural last lava front approaches dry working face",func():return s.elapsed_ticks==3262,25.)
		assert(s.elapsed_ticks==3262 and s.cells[POCKET]=="lava" and s.cells[SEAM]=="lava" and s.cells[FACE]=="floor" and s.erosion_cracks[FACE]>.9)
		var before:=sample(i)
		native_order(i,FACE);g._process(0.)
		assert(s.elapsed_ticks==3262 and segments.is_empty() and motions.is_empty() and w.pos==before[2])
		assert(w.state=="direct_move" and w.target==FACE and w.path==[FACE],str(g.sim.message))
		clock_until("five real approach ticks with cracked dry ground still intact",func():return s.elapsed_ticks==3267,2.)
		assert(s.elapsed_ticks==3267 and s.cells[FACE]=="floor" and w.cell==START and w.pos.x<START.x and w.pos.x>FACE.x and w.pos.y==START.y and segments.size()==5 and motions.size()==5)
		var prior:=sample(i);var prior_wheel:=wheel_at(i).basis;var stock:=accounting(i)
		native_order(i,START);g._process(0.)
		assert(w.state=="direct_move" and w.target==START and w.path==[START] and w.pos==prior[2] and w.cell==START and s.partial_edge_neighbor(w.cell,w.pos)==FACE and accounting(i)==stock and wheel_at(i).basis.is_equal_approx(prior_wheel) and segments.size()==5 and motions.size()==5)
		key(KEY_F5);var saved:=Save.read_slot()
		assert(saved.state.workers[i]==w and saved.state.cells[FACE]=="floor" and saved.state.elapsed_ticks==3267)
		print("DIGGER69_EROSION_REVERSE_F5_OK t=",s.elapsed_ticks," partial=",w.pos," hidden forward endpoint=",FACE," route=",w.path," actual five motion events, zero on reversal")
		quit();return
	if "erosion-burn" in args:
		var old:=Save.read_slot()
		assert(old.state.workers[i]==w and s.elapsed_ticks==old.state.elapsed_ticks and s.elapsed_ticks==3267 and s.cells[FACE]=="floor" and w.path==[START] and s.partial_edge_neighbor(w.cell,w.pos)==FACE)
		var events:Array=[];var prior_wheel:=wheel_at(i).basis;var prior:=w.duplicate(true);var stock:=accounting(i)
		var observe_front:=func(cells):
			if cells.has(FACE):events.append([s.elapsed_ticks,w.pos,w.path.duplicate(),s.cells[FACE]])
		s.erosion_front_breached.connect(observe_front)
		clock_until("genuine last scheduled erosion front burns",func():return s.cells[FACE]=="lava",2.)
		s.erosion_front_breached.disconnect(observe_front)
		assert(events==[[3268,prior.pos,[START],"lava"]] and s.elapsed_ticks==3268)
		assert(w.state=="idle" and w.cell==START and w.pos==Vector2(START) and w.path.is_empty() and w.vehicle=="small_digger" and w.get("vehicle_paid_crystals")==1 and w.get("driver",false) and w.get("independent_driver",false))
		assert(segments.is_empty() and motions.is_empty() and wheel_at(i).basis.is_equal_approx(prior_wheel) and not s.failed and s.active_worker_count()==s.workers.size())
		assert(s.crystals==stock[2] and s.delivered_crystals==stock[3] and s.ore==stock[1] and s.cells[START]=="floor")
		var safe_state:=w.duplicate(true);native_order(i,FACE);g._process(0.)
		assert(w==safe_state and segments.is_empty() and motions.is_empty())
		key(KEY_F5);var saved:=Save.read_slot()
		assert(saved.state.cells[FACE]=="lava" and saved.state.workers[i]==w and saved.state.elapsed_ticks==3268)
		print("DIGGER69_EROSION_COLD_REPLAN_OK ",events," emergency safe=",w.cell," paid driver/receipt retained; no ghost motion/wheel; flooded route refused")
		quit();return
	if "capture" in args:
		assert(w.cell==START and w.state=="idle" and w.pos==Vector2(START))
		assert(s.revealed.has(ORIGINAL) and s.cells[ORIGINAL]=="floor" and s.cells[NEXT_EDGE]=="floor")
		native_order(i,ORIGINAL);assert(w.state=="direct_move" and w.path.front()==NEXT_EDGE)
		clock_until("paid rig physically traverses partial dry edge",func():return w.cell==START and w.pos.x>=25.4 and w.pos.x<25.65,5.)
		var current:=sample(i)
		assert(segments.size()>0 and motions.size()==segments.size() and w.pos.x>25.4 and w.pos.y==16.)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.workers[i]==w and slot.state.elapsed_ticks==s.elapsed_ticks)
		print("DIGGER69_SHARED_EDGE_F5_OK ",current," segments=",segments)
		quit();return
	var slot:=Save.read_slot();assert(slot.state.workers[i]==w and slot.state.elapsed_ticks==s.elapsed_ticks)
	if "finish" in args:
		assert(w.state=="direct_move" and w.cell==START and w.pos.x>25.2 and w.pos.x<25.7 and w.pos.y==16. and w.path.front() in [START,NEXT_EDGE])
		var target:Vector2i=w.target;var previous:Vector2=w.pos;var start_pos:Vector2=w.pos
		var distance:=0.;var rendered_roll:=0.;var stock:=accounting(i)
		for f in 500:
			if w.state=="idle":break
			var wheel:=wheel_at(i);var prior:Basis=wheel.basis;var old_events:=segments.size()
			g._process(1./30.);frame+=1
			var local_distance:=0.
			for n in range(old_events,segments.size()):
				var event:Array=segments[n];var begin:Vector2=event[2];var end:Vector2=event[3];var delta:=end-begin
				assert(begin.is_equal_approx(previous) and (absf(delta.x)<.00001 or absf(delta.y)<.00001) and delta.length()<=.0521 and delta.length()>.00001)
				local_distance+=delta.length();distance+=delta.length();previous=end
			var roll:float=prior.get_rotation_quaternion().angle_to(wheel.basis.get_rotation_quaternion())
			var expected:float=local_distance/(.1575*g.world.fleets[i].scale.z)
			assert(absf(roll-expected)<.001,str([roll,expected,local_distance]))
			rendered_roll+=roll
		assert(w.state=="idle" and w.cell==target and w.pos==Vector2(target) and previous.is_equal_approx(Vector2(target)) and not segments.is_empty() and motions.size()==segments.size())
		assert(accounting(i).slice(1)==stock.slice(1) and distance>=start_pos.distance_to(Vector2(target))-.00001)
		key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
		print("DIGGER69_COLD_FINISH_OK actual target=",target," start=",start_pos," travel=",distance," roll=",rendered_roll," steps=",segments.size()," motor=",motions.size()," paid no inventory change")
		quit();return
	assert(w.state=="direct_move" and w.cell==START and w.path.front()==NEXT_EDGE and w.pos.x>25.4 and w.pos.x<25.65 and w.pos.y==16.)
	var dest:Vector2i=FURTHER if "forward" in args else START if "back" in args or "repeat" in args else WALL_TARGET if "invalid" in args else CORNER
	var pre:=sample(i);var old_w:=w.duplicate(true);var before_basis:Basis=wheel_at(i).basis;var stock:=accounting(i)
	native_order(i,dest);g._process(0.)
	var after:=sample(i);var command_wheel:float=before_basis.get_rotation_quaternion().angle_to(wheel_at(i).basis.get_rotation_quaternion())
	var immediate:float=Vector2(pre[2]).distance_to(after[2])
	assert(s.elapsed_ticks==pre[0] and segments.is_empty() and motions.is_empty() and command_wheel<.0001 and accounting(i)==stock)
	if "invalid" in args:
		assert(w==old_w);print("DIGGER69_INVALID_LIVE_EDGE_OK ",pre," -> ",after);quit();return
	assert(w.target==dest)
	print("DIGGER69_NATIVE_RETARGET kind=",args," before=",pre," after click=",after," no-tick position delta=",immediate," wheel angle delta=",command_wheel)
	if "baseline" not in args:
		assert(immediate<.00001 and after[1]==pre[1] and after[6].is_equal_approx(pre[6]) and not w.path.is_empty())
		if dest==FURTHER:assert(w.path.front()==NEXT_EDGE)
		elif dest==START:assert(w.path==[START])
		elif dest==CORNER:assert(w.path==[START,CORNER])
		key(KEY_F5);assert(Save.read_slot().state.workers[i]==w and Save.read_slot().state.elapsed_ticks==s.elapsed_ticks)
		print("DIGGER69_FIXED_INPUT_F5_OK ",args," route=",w.path)
		if "input-only" in args:quit();return
	var start:int=s.elapsed_ticks
	clock_until("first actual movement tick after retarget",func():return s.elapsed_ticks>start,2.)
	var tick_one:=sample(i);var wheel_angle:float=before_basis.get_rotation_quaternion().angle_to(wheel_at(i).basis.get_rotation_quaternion())
	print("DIGGER69_FIRST_TICK kind=",args," state=",tick_one," segments=",segments," route motor events=",motions," wheel cycle=",wheel_angle)
	assert(s.elapsed_ticks==start+1)
	if "baseline" in args:
		assert(immediate>.4 and after[2]==Vector2(START),"archived expected snap")
		if "back" in args:assert(segments.is_empty() and w.state=="idle")
		else:assert(segments.size()==1 and segments[0][2]==Vector2(START) and wheel_angle>0.)
		print("DIGGER69_ARCHIVED_JUMP_REPRO_OK ",args)
	else:
		assert(immediate<.00001 and after[1]==pre[1])
		assert(segments.size()==1 and segments[0][2]==pre[2] and motions.size()==1 and absf(wheel_angle-Vector2(segments[0][2]).distance_to(segments[0][3])/(.1575*g.world.fleets[i].scale.z))<.001)
		var d:Vector2=segments[0][3]-segments[0][2];assert(absf(d.y)<.00001 and (d.x>0. if dest==FURTHER else d.x<0.))
		print("DIGGER69_FIXED_CONTINUITY_FIRST_TICK_OK ",args)
		if "repeat" in args:
			var before_repeat:=sample(i);var repeat_wheel:Basis=wheel_at(i).basis;var repeat_stock:=accounting(i);var count:=segments.size()
			native_order(i,FURTHER);g._process(0.)
			assert(w.target==FURTHER and w.pos==before_repeat[2] and w.cell==START and w.path.front()==NEXT_EDGE and accounting(i)==repeat_stock and wheel_at(i).basis.is_equal_approx(repeat_wheel) and segments.size()==count)
			key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
			print("DIGGER69_REVERSE_THEN_FORWARD_F5_OK pos=",w.pos," route=",w.path," no extra motor/wheel event");quit();return
	key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
	quit()

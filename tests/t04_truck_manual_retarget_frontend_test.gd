extends "res://tests/t04_standard_camera_lesson.gd"
# Real paid Small Transport Truck, actual menu/screens and right-clicks.
# Old build jumps backward at input; candidate must preserve its current
# physical edge and spend only actual travelled distance on its wheels.
const START:=Vector2i(4,6)
const NEXT_EDGE:=Vector2i(5,6)
const ORIGINAL:=Vector2i(8,6)
const FORWARD:=Vector2i(7,6)
const BACK:=START
const SIDE:=Vector2i(4,5)
const WATER:=Vector2i(4,7)
var segments:Array=[]
func wheel(i:int)->Basis:return g.world.fleets[i].find_child("Wheel0",true,false).basis
func rig_pos(i:int)->Vector3:return g.world.fleets[i].global_position
func visual_sig(i:int)->Array:
	var rig:Node3D=g.world.fleets[i]
	var tire:Node3D=rig.find_child("Wheel0",true,false)
	return [rig.global_basis,tire.global_basis,tire.basis,float(rig.get_meta("truck_steer",0.)),float(rig.get_meta("truck_facing",0.))]
func same_visual(a:Array,b:Array)->bool:
	return a[0].is_equal_approx(b[0]) and a[1].is_equal_approx(b[1]) and a[2].is_equal_approx(b[2]) and is_equal_approx(a[3],b[3]) and is_equal_approx(a[4],b[4])
func observe(i:int):
	g.sim.vehicle_route_segment.connect(func(idx,kind,from,to):if idx==i and kind=="small_truck":segments.append([from,to]))
func truck()->int:return g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
func select_paid(i:int):
	key(KEY_1)
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(g.sim.workers[i].cell,8.,angle);g.world.render(g.sim,0.)
		var rig:Node3D=g.world.fleets[i]
		var box:AABB=rig.get_meta("pick_bounds")
		var center:Vector2=g.world.cam.unproject_position(rig.to_global(box.get_center()))
		for y in range(-65,66,3):
			for x in range(-55,56,3):
				var at:=center+Vector2(x,y)
				if not Rect2(170,75,960,465).has_point(at) or g.world._is_crew_pointer_blocked(at):continue
				var p:Vector2i=g.world._pick(at)
				if g.world._pick_vehicle(at,g.world._pick_distance_sq,p)==i:
					input_click(at);g._process(0.);await process_frame
					if g._selected_vehicle==i:return
	assert(false,"real paid Truck selection unavailable")
func command(c:Vector2i):
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var received:Array=[];var watch:=func(p):received.append(p)
	g.world.ground_command.connect(watch);right_cell(c);g.world.ground_command.disconnect(watch)
	g._process(0.);await process_frame
	assert(received==[c],str([c,received]))
func live_receipt(w:Dictionary)->bool:
	return w.vehicle=="small_truck" and w.get("driver",false) and w.get("vehicle_paid_crystals",0)>0 and w.cargo.is_empty() and w.cargo_units.is_empty()
func pos_sig(i:int)->Array:
	var s=g.sim
	return [s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.truck_delivered,s.piles.duplicate(true),s.workers[i].cargo,s.workers[i].cargo_units.duplicate(),s.workers[i].get("vehicle_paid_crystals",0)]
func go():
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_lesson(3)
		var s=g.sim
		for order in [[Vector2i(1,3),KEY_2],[Vector2i(1,2),KEY_3],[PAD,KEY_4],[AIR,KEY_5]]:
			cell(order[0],order[1])
		cell(AIR,KEY_1);await press(g.hud._transport_action)
		clock_until("actual T04 driver course completed",func():return s.workers.any(func(w):return w.get("driver",false)),40.)
		var stock:Array=[s.ore,s.crystals]
		cell(PAD,KEY_T);clock_until("real paid Small Truck delivered and boarded",func():return truck()>=0 and s.workers[truck()].state=="idle",40.)
		var i:=truck();var w:Dictionary=s.workers[i]
		assert(live_receipt(w) and s.crystals<stock[1] and s.crystals==stock[1]-w.vehicle_paid_crystals and not s.auto_collect)
		clock_until("actual vehicle appearance finished",func():return not g.world._land_vehicle_arrivals.has(i),6.)
		await select_paid(i);await command(START)
		clock_until("actual truck arrives at dry four-way junction",func():return w.state=="idle" and w.cell==START,45.)
		assert(s.cells[WATER]=="water" and s.cells[START]=="floor" and s.cells[NEXT_EDGE]=="floor" and s.cells[SIDE]=="floor")
		await select_paid(i);await command(ORIGINAL)
		assert(w.state=="direct_move" and w.path.front()==NEXT_EDGE and w.target==ORIGINAL)
		clock_until("actual halfway part of horizontal edge",func():return w.cell==START and w.pos.x>4.35 and w.pos.x<4.75,10.)
		assert(is_equal_approx(w.pos.y,6.) and live_receipt(w))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="t04" and slot.state.workers[i]==w and slot.state.elapsed_ticks==s.elapsed_ticks)
		print("T04_TRUCK_RETARGET_PREINPUT_F5_OK paid=",w.vehicle_paid_crystals," source=",w.cell," pos=",w.pos," next=",w.path.front()," target=",w.target," tick=",s.elapsed_ticks)
		quit();return
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var i:=truck();assert(g.current_id=="t04" and i>=0)
	var w:Dictionary=s.workers[i];assert(live_receipt(w) and w==old.state.workers[i] and s.elapsed_ticks==old.state.elapsed_ticks and s.piles==old.state.piles and s.crystals==old.state.crystals and s.ore==old.state.ore)
	observe(i)
	if "repeat" in a:
		assert(w.state=="direct_move" and w.target==BACK and w.path==[START] and w.pos.x>4.35 and w.pos.x<4.75)
		var saved_pos:Vector2=w.pos
		clock_until("real reverse motion proceeds along previous edge after cold",func():return w.pos.x<4.25 and w.pos.x>4.10,5.)
		assert(w.cell==START and w.pos.y==6. and not segments.is_empty())
		for event:Array in segments:
			assert(is_equal_approx(event[0].y,6.) and is_equal_approx(event[1].y,6.) and event[1].x<event[0].x)
		await select_paid(i)
		var stock:Array=pos_sig(i);var body:=rig_pos(i);var visual:=visual_sig(i);var before:Vector2=w.pos;segments.clear()
		await command(FORWARD)
		assert(w.pos==before and w.cell==START and w.target==FORWARD and w.path.front()==NEXT_EDGE and pos_sig(i)==stock and segments.is_empty() and rig_pos(i).is_equal_approx(body) and same_visual(visual,visual_sig(i)))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="t04" and slot.state.workers[i]==w and slot.state.elapsed_ticks==s.elapsed_ticks)
		print("T04_TRUCK_RETARGET_REPEAT_REVERSE_F5_OK cold ",saved_pos," reversed to ",before," then new forward click no jump/rotation/wheel event, path=",w.path);quit();return
	if "finish" in a:
		assert(w.state=="direct_move" and w.cell==START and w.pos.x>4.10 and w.pos.x<4.75 and w.path.front() in [START,NEXT_EDGE])
		var target:Vector2i=w.target;var source:Vector2=w.pos;var start_basis:=wheel(i);var stock:Array=pos_sig(i);var previous:Vector2=w.pos
		for f in 1800:
			if w.state=="idle":break
			g._process(1./30.);frame+=1
		assert(w.cell==target and w.state=="idle" and w.pos==Vector2(target) and not segments.is_empty())
		var traced:=0.
		for event:Array in segments:
			var begin:Vector2=event[0];var end:Vector2=event[1];var d:=end-begin
			assert(begin.is_equal_approx(previous) and (absf(d.x)<.00001 or absf(d.y)<.00001) and d.length()<=.15 and d.length()>.00001)
			traced+=d.length();previous=end
		assert(previous.is_equal_approx(Vector2(target)) and traced>=source.distance_to(Vector2(target))-.00001)
		assert(wheel(i).is_equal_approx(start_basis.rotated(Vector3.RIGHT,traced/(.165*g.world.fleets[i].scale.y))),str([traced,wheel(i),start_basis]))
		assert(pos_sig(i).slice(1)==stock.slice(1))
		print("T04_TRUCK_RETARGET_COLD_FINISH_OK original pos=",source," target=",target," actual segments=",segments.size()," traced=",traced," exact wheel roll no inventory/stock change");quit();return
	assert(w.state=="direct_move" and w.cell==START and w.path.front()==NEXT_EDGE and w.target==ORIGINAL and w.pos.x>4.35 and w.pos.x<4.75)
	await select_paid(i)
	var before:Dictionary=w.duplicate(true);var stock:Array=pos_sig(i);var start_wheel:=wheel(i);var start_body:=rig_pos(i);var initial_visual:=visual_sig(i)
	await command(WATER)
	assert(w==before and pos_sig(i)==stock and wheel(i).is_equal_approx(start_wheel) and rig_pos(i).is_equal_approx(start_body) and same_visual(initial_visual,visual_sig(i)) and segments.is_empty())
	var target:Vector2i=FORWARD if "forward" in a else BACK if "back" in a else SIDE
	assert("forward" in a or "back" in a or "side" in a)
	await command(target)
	var now:Vector2=w.pos;var distance:float=Vector2(before.pos).distance_to(now)
	assert(w.target==target and w.state=="direct_move" and pos_sig(i)==stock and segments.is_empty() and wheel(i).is_equal_approx(start_wheel))
	if "baseline" in a:
		assert(now==Vector2(START) and distance>.35 and rig_pos(i).distance_to(start_body)>.35)
		print("T04_TRUCK_RETARGET_BASELINE_JUMP_OK dest=",target," prior=",before.pos," snapped=",now," jump=",distance," visible_body_jump=",rig_pos(i).distance_to(start_body)," no motion event and zero wheel roll")
		quit();return
	assert(now==before.pos and distance==0. and rig_pos(i).is_equal_approx(start_body) and same_visual(initial_visual,visual_sig(i)) and w.cell==START and not w.path.is_empty() and w.path.front() in [START,NEXT_EDGE])
	if target==FORWARD:assert(w.path.front()==NEXT_EDGE)
	if target==BACK:assert(w.path==[START])
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="t04" and slot.state.workers[i]==w and slot.state.elapsed_ticks==s.elapsed_ticks)
	print("T04_TRUCK_RETARGET_FIXED_F5_OK dest=",target," exact prior=",before.pos," unchanged=",now," path=",w.path," no motion/wheels/credit at input");quit()

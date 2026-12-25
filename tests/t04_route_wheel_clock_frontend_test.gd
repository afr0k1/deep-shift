extends "res://tests/building_dependencies_frontend_test.gd"
const Save=preload("res://game/mission_save.gd")
func actual_scenario():
	var training:Button
	for node in g.menu._content.get_children():
		if node is Button and node.text=="Обучение":training=node
	assert(training!=null);input_click(training.get_global_rect().get_center());await process_frame
	input_click(g.menu._rows[3].get_global_rect().get_center());await process_frame
	var launch:Button=g.menu._rows[3].get_node(g.menu._rows[3].focus_neighbor_right)
	assert(not launch.disabled);input_click(launch.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);assert(g.current_id=="t04")
func truck_index()->int:return g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
func wheel_basis(i:int)->Basis:return g.world.fleets[i].find_child("Wheel0",true,false).basis
func advance_step()->void:g.sim.advance(Sim.STEP)
func sample_body(i:int,n:int)->float:
	var w:Dictionary=g.sim.workers[i];var distance:=0.
	for k in n:
		var p:Vector2=w.pos;advance_step();distance+=p.distance_to(w.pos)
	return distance
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="t04")
		var i:=truck_index();assert(i>=0 and g.sim.workers[i].state=="direct_move" and not g.sim.workers[i].path.is_empty())
		var rig:Node3D=g.world.fleets[i];var previous:=wheel_basis(i);var distance:=sample_body(i,5)
		assert(distance>.05);g.world.render(g.sim,5.*Sim.STEP/.8)
		assert(wheel_basis(i).is_equal_approx(previous.rotated(Vector3.RIGHT,distance/(.165*rig.scale.y))))
		var rest:=wheel_basis(i);g._process(0.);g._process(0.);assert(wheel_basis(i).is_equal_approx(rest))
		clock_until("saved ordinary vehicle completes real route",func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==Vector2i(6,4),50.)
		print("TRUCK_ROUTE_WHEEL_COLD_OK no phantom load rotation; exact post-load real distance=",distance," destination=",g.sim.workers[i].cell)
		quit();return
	await actual_scenario()
	for order in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:act(order[0],order[1])
	act("dig",Vector2i(2,1));await process_frame
	assert(g.hud._transport_action.visible and not g.hud._transport_action.disabled);input_click(g.hud._transport_action.get_global_rect().get_center())
	clock_until("real driver graduates",func():return g.sim.workers.any(func(w):return w.get("driver",false)),25.)
	act("vehicle_truck",Vector2i(1,1));clock_until("actual paid delivery and entry",func():return truck_index()>=0 and g.sim.workers[truck_index()].state=="idle",40.)
	var i:=truck_index();g._process(0.);var w:Dictionary=g.sim.workers[i];var rig:Node3D=g.world.fleets[i]
	key(KEY_1);g.world.vehicle_pressed.emit(i);g.world.ground_command.emit(Vector2i(6,4));assert(w.state=="direct_move")
	var corner:=Vector2i(-1,-1);var last:Vector2i=w.cell
	for j in range(w.path.size()-1):
		if w.path[j]-last!=w.path[j+1]-w.path[j]:corner=w.path[j];break
		last=w.path[j]
	assert(corner!=Vector2i(-1,-1),str(w.path))
	for n in 1100:
		if w.cell!=corner and w.pos.distance_to(Vector2(corner))<.42 and w.pos.distance_to(Vector2(corner))>.12:break
		advance_step();g.world.render(g.sim,Sim.STEP/.8)
	assert(w.cell!=corner and w.pos.distance_to(Vector2(corner))<.42)
	var start:Vector2=w.pos;var start_basis:=wheel_basis(i);var actual:=0.;var count:=0
	for n in 300:
		var previous:Vector2=w.pos;advance_step();actual+=previous.distance_to(w.pos);count+=1
		if w.cell==corner and w.pos.distance_to(Vector2(corner))>.32:break
	assert(w.cell==corner and w.pos.distance_to(Vector2(corner))>.32)
	var chord:float=start.distance_to(w.pos);assert(actual-chord>.07,str([corner,start,w.pos,actual,chord]))
	g.world.render(g.sim,float(count)*Sim.STEP/.8)
	var axle_radius:=.165*rig.scale.y
	var expected:=start_basis.rotated(Vector3.RIGHT,actual/axle_radius)
	var old:=start_basis.rotated(Vector3.RIGHT,chord/axle_radius)
	if "baseline" in args:
		assert(wheel_basis(i).is_equal_approx(old) and not wheel_basis(i).is_equal_approx(expected),str([actual,chord]))
		print("TRUCK_ROUTE_WHEEL_BASELINE corner=",corner," true path=",actual," net chord=",chord," old wheel underrotated by ",rad_to_deg((actual-chord)/axle_radius)," degrees")
		quit();return
	assert(wheel_basis(i).is_equal_approx(expected) and not wheel_basis(i).is_equal_approx(old),str([actual,chord,wheel_basis(i),expected]))
	var rest:=wheel_basis(i);g._process(0.);g._process(0.);assert(wheel_basis(i).is_equal_approx(rest))
	key(KEY_ESCAPE);var tick:int=g.sim.elapsed_ticks;g._process(.5);g._process(.5);assert(wheel_basis(i).is_equal_approx(rest) and g.sim.elapsed_ticks==tick)
	key(KEY_ESCAPE);g._process(0.);assert(w.state=="direct_move")
	key(KEY_F5);assert(Save.read_slot().state.workers[i].state=="direct_move")
	print("TRUCK_ROUTE_WHEEL_WRITE_OK corner=",corner," actual path=",actual," chord=",chord," axle=",axle_radius," real angle=",rad_to_deg(actual/axle_radius)," unadvanced redraw and Pause stable")
	quit()

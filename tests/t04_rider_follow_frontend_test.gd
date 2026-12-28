extends "res://tests/m11_empty_rider.gd"
# Native scene input on a freshly commissioned T04 Rider, then real F5
# and cold Continue. T04 is not fog-enabled and has only one training
# boat; hidden/occupied water are tested separately by the simulation contract.
const T04_PAD:=Vector2i(1,1)
const T04_AIR:=Vector2i(2,1)
const T04_DOCK:=Vector2i(1,7)
const T04_PARK:=Vector2i(13,3)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if not await run_case("cold" in args):
		quit(1);return
	quit(0)

func key_edge(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	root.push_input(e,true)

func face(i:int,direction:Vector2i)->bool:
	for k in 4:
		if g.world.follow_cursor_direction(i)==direction:return true
		key(KEY_LEFT);g._process(0.)
	return g.world.follow_cursor_direction(i)==direction

func until_fast(done:Callable,max_frames:int)->bool:
	for i in max_frames:
		if done.call():return true
		g.sim.advance(.05);g._update_fog()
	return done.call()

func until_active(done:Callable,max_frames:int)->bool:
	for i in max_frames:
		if done.call():return true
		g._process(1./30.)
	return done.call()

func child_button(node:Node,caption:String)->Button:
	if node is Button and node.is_visible_in_tree() and node.text==caption:return node
	for ch in node.get_children():
		var result:=child_button(ch,caption)
		if result!=null:return result
	return null

func run_case(cold:bool)->bool:
	if cold:
		var saved:=Save.read_slot()
		assert(saved.mission_id=="t04" and saved.version==Save.VEHICLE_LESSON_PACE_VERSION)
		var rid:int=saved.state.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
		assert(rid>=0)
		var q:Dictionary=saved.state.workers[rid]
		assert(q.cell==Vector2i(3,7) and q.target==Vector2i(4,7) and q.state=="rider_manual_move" and q.pos.x>3.2 and q.pos.x<4.0)
		assert(g.menu._continue_available)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false)
		var w:Dictionary=g.sim.workers[rid]
		assert(g.current_id=="t04" and g.world.visible and w.pos==q.pos and w.target==q.target and w.path==q.path and g._follow_held_key==KEY_NONE)
		var bank:=[g.sim.ore,g.sim.crystals,g.sim.truck_delivered]
		assert(until_active(func():return w.state=="idle",180))
		assert(w.cell==Vector2i(4,7))
		for n in 90:g._process(1./30.)
		assert(w.state=="idle" and w.cell==Vector2i(4,7) and w.pos==Vector2(w.cell) and g._follow_held_key==KEY_NONE)
		assert([g.sim.ore,g.sim.crystals,g.sim.truck_delivered]==bank)
		print("T04_RIDER_COLD_EDGE_OK saved ",q.pos," only reaches ",w.cell,"; no key replay")
		g._process(0.);assert(pick_rig(g.world.fleets[rid],rid))
		key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==rid)
		assert(face(rid,Vector2i.DOWN))
		key_edge(KEY_UP,true)
		assert(until_active(func():return w.cell==Sim.LESSON_WATER_TARGET and w.state=="idle",360))
		key_edge(KEY_UP,false);assert(g.world.follow_cursor_direction(rid)==Vector2i.DOWN)
		assert(g.sim.vehicle_lesson().water and not g.sim.vehicle_lesson().lava and not g.sim.finished)
		assert(w.sailor and w.vehicle=="rapid_rider" and w.get("rider_manual",false))
		print("T04_RIDER_F3_HELD_ARRIVAL_OK ",w.cell," bank unchanged")
		key(KEY_F1);g._process(0.)
		assert(until_fast(func():return g.sim.workers.any(func(w):return w.state=="idle" and w.vehicle==""),900))
		act("dig",T04_PAD);g.hud._transport_action.pressed.emit()
		assert(until_fast(func():return g.sim.workers.any(func(w):return w.get("pilot",false)),500))
		var pilot:int=g.sim.workers.find_custom(func(w):return w.get("pilot",false) and w.vehicle=="")
		assert(pilot>=0)
		g._process(0.);key(KEY_1);g.world.miner_pressed.emit(pilot);g.world.parked_vehicle_pressed.emit(T04_PARK)
		assert(g.hud._parking_action.text=="Сесть" and not g.hud._parking_action.disabled)
		g.hud._parking_action.pressed.emit()
		assert(until_fast(func():return g.sim.workers[pilot].vehicle=="tunnel_scout",800))
		g._process(0.);key(KEY_1);g.world.vehicle_pressed.emit(pilot)
		key(KEY_F2);assert(face(pilot,Vector2i.RIGHT));key(KEY_UP)
		assert(until_active(func():return g.sim.workers[pilot].cell==Sim.LESSON_LAVA_TARGET and g.sim.workers[pilot].state=="idle",360))
		assert(g.sim.vehicle_lesson().lava and not g.sim.finished)
		key(KEY_F3);assert(face(pilot,Vector2i.RIGHT));key(KEY_UP)
		assert(until_active(func():return g.sim.finished,360))
		g._process(0.)
		assert(g.completed.has("t04") and g.sim.vehicle_lesson().flight and g.sim.vehicle_lesson().water and g.sim.truck_delivered>=2)
		print("T04_RIDER_REAL_VICTORY_OK truck ",g.sim.truck_delivered," water/flight true, cold cardinal move")
		return true

	assert(not FileAccess.file_exists(Save.SLOT))
	var training:=child_button(g.menu,"Обучение");assert(training!=null)
	input_click(training.get_global_rect().get_center());await process_frame
	var row:Button
	for b in g.menu._rows:
		if b.tooltip_text==Campaign.entry("t04",[]).title:row=b;break
	assert(row!=null)
	input_click(row.get_global_rect().get_center());await process_frame
	var launch:Button=row.get_node(row.focus_neighbor_right)
	assert(not launch.disabled)
	input_click(launch.get_global_rect().get_center());await process_frame
	g.set_process(false);assert(g.current_id=="t04" and not g.sim.vehicle_lesson().water)
	for entry in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",T04_PAD],["support_station",T04_AIR]]:act(entry[0],entry[1])
	act("dig",T04_AIR);g.hud._transport_action.pressed.emit()
	assert(until_fast(func():return g.sim.workers.any(func(w):return w.get("driver",false)),260))
	act("vehicle_truck",T04_PAD)
	assert(until_fast(func():return g.sim.workers.any(func(w):return w.vehicle=="small_truck"),260))
	for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:act("dig",c)
	assert(until_fast(func():return g.sim.piles.size()>=3,500))
	g.hud.priority_requested.emit("toggle_auto_collect")
	assert(until_fast(func():return g.sim.truck_delivered>=2,2200))
	assert(until_fast(func():return g.sim.workers.any(func(w):return w.state=="idle" and w.vehicle==""),900))
	g._process(0.);act("dig",T04_DOCK);g.hud._transport_action.pressed.emit()
	assert(until_fast(func():return g.sim.workers.any(func(w):return w.get("sailor",false)),500))
	act("vehicle_rider",T04_DOCK)
	assert(until_fast(func():return g.sim.workers.any(func(w):return w.vehicle=="rapid_rider"),500))
	var rid:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
	var w:Dictionary=g.sim.workers[rid]
	assert(w.sailor and w.get("rider_manual",false) and w.state=="idle" and w.cell==Vector2i(2,7))
	g._process(0.);assert(pick_rig(g.world.fleets[rid],rid))
	key(KEY_F2);assert(g.world.view_mode=="shoulder" and g.world.camera_worker==rid and g._selected_vehicle==rid)
	assert(face(rid,Vector2i.RIGHT))
	key(KEY_LEFT);g._process(0.);assert(g.world.follow_cursor_direction(rid)==Vector2i.UP)
	key(KEY_RIGHT);g._process(0.);assert(g.world.follow_cursor_direction(rid)==Vector2i.RIGHT)
	assert(face(rid,Vector2i.UP))
	var unchanged:=[w.cell,w.pos,w.state,w.path.duplicate(),w.target,w.vehicle,w.sailor]
	assert(g.sim.cells.get(w.cell+Vector2i.UP)=="floor")
	key(KEY_UP);key(KEY_X);key(KEY_Z)
	assert([w.cell,w.pos,w.state,w.path,w.target,w.vehicle,w.sailor]==unchanged)
	assert(not g.sim.can_follow_strafe(rid))
	assert(face(rid,Vector2i.RIGHT))
	key(KEY_UP)
	assert(until_active(func():return w.state=="idle",180))
	assert(w.cell==Vector2i(3,7) and g.world.follow_cursor_direction(rid)==Vector2i.RIGHT)
	key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==rid)
	assert(face(rid,Vector2i.RIGHT));key(KEY_DOWN)
	assert(until_active(func():return w.state=="idle",180))
	assert(w.cell==Vector2i(2,7) and g.world.follow_cursor_direction(rid)==Vector2i.RIGHT)
	print("T04_RIDER_F2_F3_TURN_AND_BACK_OK dry/strafe rejected, actual ",w.cell)
	key_edge(KEY_UP,true)
	assert(until_active(func():return w.cell==Vector2i(3,7) and w.pos.x>3.2 and w.pos.x<4.0,240))
	assert(w.state=="rider_manual_move" and w.target==Vector2i(4,7) and g.world.follow_cursor_direction(rid)==Vector2i.RIGHT)
	key(KEY_F5)
	var saved:=Save.read_slot();assert(saved.version==Save.VEHICLE_LESSON_PACE_VERSION and saved.state.workers[rid].pos==w.pos)
	assert(saved.state.workers[rid].path==w.path and saved.state.workers[rid].target==w.target)
	print("T04_RIDER_HELD_MID_EDGE_F5_OK ",w.cell," ",w.pos," -> ",w.target)
	return true

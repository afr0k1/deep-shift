extends "support/lesson_screen_player.gd"
const Sim=preload("res://game/mine_sim.gd")
const PAD:=Vector2i(1,1)
const AIR:=Vector2i(2,1)
const DOCK:=Vector2i(1,7)
const PARK:=Vector2i(13,3)
func select_actor(kind:String,obj):
	key(KEY_1)
	var node:Node3D=g.world.miners[obj] if kind=="worker" else g.world.parked[obj] if kind=="parked" else g.world.fleets[obj]
	for rotation in 12:
		var center:Vector2=g.world.cam.unproject_position(node.global_position+Vector3.UP*.35)
		for y in range(-24,25,3):
			for x in range(-24,25,3):
				var at:=center+Vector2(x,y)
				if not Rect2(170,75,960,465).has_point(at):continue
				var c=g.world._pick(at);var dist:float=g.world._pick_distance_sq
				var driver:int=g.world._pick_vehicle(at,dist,c)
				var parked:Vector2i=g.world._pick_parked_vehicle(at,dist,c)
				var miner:int=g.world._pick_miner(at,dist)
				if (kind=="vehicle" and driver==obj) or (kind=="parked" and driver<0 and parked==obj) or (kind=="worker" and driver<0 and not g.world.parked.has(parked) and miner==obj):
					input_click(at);return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"actor not visible: "+str(obj))
func right_cell(c:Vector2i):
	var at:=Vector2.INF
	for j in 35:
		at=screen_cell(c)
		if at.is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(at.is_finite(),str(c))
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
func go():
	await launch_lesson(3)
	for order in [[Vector2i(1,3),KEY_2],[Vector2i(1,2),KEY_3],[PAD,KEY_4],[AIR,KEY_5]]:
		cell(order[0],order[1])
	cell(AIR,KEY_1);await press(g.hud._transport_action)
	clock_until("driver trained",func():return g.sim.workers.any(func(w):return w.get("driver",false)),40.)
	cell(PAD,KEY_T);clock_until("truck ready",func():return g.sim.workers.any(func(w):return w.vehicle=="small_truck"),40.)
	for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:cell(c,KEY_1)
	clock_until("unclaimed freight",func():return g.sim.piles.size()>=3,50.)
	await press(g.hud._auto_button);assert(g.sim.auto_collect)
	clock_until("physical truck load",func():return g.sim.workers.any(func(w):return w.vehicle=="small_truck" and not w.get("cargo_units",{}).is_empty()),65.)
	await shot("t04-truck-load")
	clock_until("truck delivery",func():return g.sim.truck_delivered>=2,80.)
	await water_and_flight()

func water_and_flight():
	assert(not g.sim.finished and not g.sim.vehicle_lesson().water and g.world.lesson_display_cell==DOCK)
	await checkpoint()
	clock_until("free crew for dock",func():return g.sim.workers.any(func(w):return w.state=="idle" and w.vehicle==""),40.)
	cell(DOCK,KEY_1);await press(g.hud._transport_action)
	clock_until("sailor trained",func():return g.sim.workers.any(func(w):return w.get("sailor",false)),40.)
	cell(DOCK,KEY_V);clock_until("Rapid Rider launched",func():return g.sim.workers.any(func(w):return w.vehicle=="rapid_rider"),40.)
	var rider:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
	select_actor("vehicle",rider);assert(g.world.selected_vehicle==rider)
	assert(g._visible_field_goal()==Sim.LESSON_WATER_TARGET);key(KEY_F9);g.world.render(g.sim,0.)
	right_cell(Sim.LESSON_WATER_TARGET)
	clock_until("boat far shore",func():return g.sim.vehicle_lesson().water,65.)
	assert(g.sim.workers[rider].cell==Sim.LESSON_WATER_TARGET and not g.sim.finished)
	await shot("t04-boat");await checkpoint()
	clock_until("free crew for pilot",func():return g.sim.workers.any(func(w):return w.state=="idle" and w.vehicle==""),40.)
	cell(PAD,KEY_1);await press(g.hud._transport_action)
	clock_until("pilot trained",func():return g.sim.workers.any(func(w):return w.get("pilot",false)),45.)
	var pilot:int=g.sim.workers.find_custom(func(w):return w.get("pilot",false))
	select_actor("worker",pilot);assert(g.world.selected_miner==pilot)
	assert(g._visible_field_goal()==PARK);key(KEY_F9);g.world.render(g.sim,0.)
	select_actor("parked",PARK);await press(g.hud._parking_action)
	clock_until("aircraft boarded",func():return g.sim.workers[pilot].vehicle=="tunnel_scout",80.)
	select_actor("vehicle",pilot);assert(g.world.selected_vehicle==pilot)
	right_cell(Sim.LESSON_LAVA_TARGET)
	clock_until("physical crossing",func():return g.sim.vehicle_lesson().lava,35.)
	assert(not g.sim.vehicle_lesson().flight and not g.sim.finished)
	await shot("t04-above-lava");await checkpoint()
	select_actor("vehicle",pilot);right_cell(Sim.LESSON_FLIGHT_TARGET)
	clock_until("landing",func():return g.sim.finished and g.sim.vehicle_lesson().flight,35.)
	assert(g.sim.workers[pilot].cell==Sim.LESSON_FLIGHT_TARGET)
	await shot("t04-complete");print("T04_WINDOW_INPUT_OK truck=",g.sim.truck_delivered," water=",g.sim.vehicle_lesson().water," lava=",g.sim.vehicle_lesson().lava," air=",g.sim.vehicle_lesson().flight);quit()

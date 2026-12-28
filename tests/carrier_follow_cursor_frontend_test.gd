extends "res://tests/carrier_practice_frontend_test.gd"
# Run the genuine existing practice phases write -> queue -> transit -> board
# in a clean isolated profile; then run this script "keyboard" -> "cold".
# No actors, resources, location, cargo or discovery flags are seeded.
const MIDDLE:=Vector2i(11,6)

func press(k:Key,down:bool):
	var e:=InputEventKey.new()
	e.keycode=k;e.physical_keycode=k;e.pressed=down
	root.push_input(e,true)

func frame_step():
	g._process(1./30.)

func payload_ok(s:int,t:int,f:int)->bool:
	var w:Dictionary=g.sim.workers[s]
	return (w.get("carrier_passenger",-1)==t and w.get("carrier_foot_passenger",-1)==f
		and g.sim.workers[t].state=="carrier_stowed" and g.sim.workers[f].state=="carrier_stowed"
		and g.sim.workers[t].pos==w.pos and g.sim.workers[f].pos==w.pos
		and g.sim.workers[t].cell==w.cell and g.sim.workers[f].cell==w.cell)

func face(s:int,d:Vector2i)->bool:
	for i in 4:
		if g.world.follow_cursor_direction(s)==d:return true
		key(KEY_LEFT);g._process(0.)
	return check(g.world.follow_cursor_direction(s)==d,"cursor rotates to "+str(d))

func sail_until(s:int,t:int,f:int,done:Callable,detail:String)->bool:
	for i in 500:
		if not check(payload_ok(s,t,f),"two actual payloads follow ship every frame"):return false
		if done.call():return true
		var old:Vector2=g.sim.workers[s].pos
		frame_step()
		var delta:Vector2=g.sim.workers[s].pos-old
		if not check(delta.length()<=.201 and (absf(delta.x)<.001 or absf(delta.y)<.001),"no teleport or diagonal motion"):return false
	return check(done.call(),detail)

func command_ground(c:Vector2i)->bool:
	focus(c)
	var hits:=0
	for turn in 72:
		g.world.render(g.sim,0.)
		for offset in [Vector3(0,.04,0),Vector3(.32,.04,0),Vector3(-.32,.04,0),Vector3(0,.04,.32),Vector3(0,.04,-.32),Vector3(.32,.04,.32),Vector3(-.32,.04,.32),Vector3(.32,.04,-.32),Vector3(-.32,.04,-.32),Vector3(0,.45,0),Vector3(0,.9,0),Vector3(0,1.5,0)]:
				var at:Vector2=g.world.cam.unproject_position(Vector3(c.x,0,c.y)+offset)
				if not root.get_visible_rect().has_point(at) or g.world._pick(at)!=c:continue
				hits+=1
				var received:=[false]
				var watch:=func(cell):received[0]=cell==c
				g.world.ground_command.connect(watch)
				for down in [true,false]:
					var e:=InputEventMouseButton.new();e.position=at;e.pressed=down;e.button_index=MOUSE_BUTTON_RIGHT
					root.push_input(e,true)
				g.world.ground_command.disconnect(watch)
				if received[0]:
					g._process(0.);return true
		key(KEY_Q)
	return check(false,"visible ground command "+str(c)+" hits="+str(hits)+" selected="+str(g._selected_vehicle)+" camera="+str(g.world.view_mode)+" revealed="+str(g.sim.revealed.has(c)))

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	if not check(not Save.read_slot(g.PRACTICE_SLOTS[ID]).is_empty(),"requires genuine board phase checkpoint"):return
	await practice("Продолжить паром")
	var s:int=g.sim.workers.find_custom(func(w):return w.vehicle=="cargo_carrier")
	if not check(g.current_id==ID and s>=0,"cold loaded practice"):return
	var w:Dictionary=g.sim.workers[s]
	var t:int=w.get("carrier_passenger",-1)
	var f:int=w.get("carrier_foot_passenger",-1)
	if not check(t>=0 and f>=0 and t!=f and s!=t and s!=f and w.get("sailor",false) and w.water_paid_crystals==4 and g.sim.workers[t].vehicle=="small_truck" and g.sim.workers[f].vehicle=="" and payload_ok(s,t,f) and g.sim.workers.size()==4,"actual sailor, paid ship, truck and foot passenger"):return
	var stock:=[g.sim.ore,g.sim.crystals]
	var args:=OS.get_cmdline_user_args()
	if "keyboard" in args:
		if not check(w.state=="direct_move" and w.target==MIDDLE,"original board phase carries both en route"):return
		if not sail_until(s,t,f,func():return w.state=="idle" and w.cell==MIDDLE,"original order arrives middle"):return
		if not check(pick_rig(g.world.fleets[s],w.cell,s),"actual carrier pick"):return
		key(KEY_F3);g._process(0.)
		if not check(g.world.view_mode=="eye" and g.world.camera_worker==s and g._selected_vehicle==s,"eye on selected actual boat"):return
		if not face(s,Vector2i.RIGHT):return
		key(KEY_UP)
		if not check(w.target==FAR and w.path==[FAR] and w.state=="direct_move","forward one known water edge"):return
		if not sail_until(s,t,f,func():return w.state=="idle" and w.cell==FAR,"forward arrival"):return
		# Forward would hit dry shore, and strafing is not available to water
		# craft. Neither may become a passenger unload or a landing request.
		if not check(g.sim.cells[LAND]!="water" and g.sim.revealed.has(LAND),"known dry shore"):return
		var keep:=[w.pos,w.state,w.path.duplicate(),w.target,g.sim.ore,g.sim.crystals]
		key(KEY_UP);key(KEY_Z);key(KEY_X)
		if not check(keep==[w.pos,w.state,w.path,w.target,g.sim.ore,g.sim.crystals] and payload_ok(s,t,f),"dry step and Z/X cannot unload, land, or strafe"):return
		key(KEY_F2);g._process(0.)
		if not check(g.world.camera_worker==s and g.world.view_mode=="shoulder","shoulder retains selected ship"):return
		if not face(s,Vector2i.RIGHT):return
		press(KEY_DOWN,true)
		if not check(w.path==[MIDDLE] and w.target==MIDDLE,"backward first edge"):return
		if not sail_until(s,t,f,func():return w.cell==MIDDLE and w.target==NEAR and w.pos.distance_to(Vector2(MIDDLE))>.10,"held backward physically completes middle edge and advances next"):return
		if not check(w.state=="direct_move" and w.path==[NEAR] and w.pos.x<MIDDLE.x and g.world.follow_cursor_direction(s)==Vector2i.RIGHT,"second edge preserves heading while reversing"):return
		var p:Vector2=w.pos
		save()
		var q:=Save.read_slot(g.PRACTICE_SLOTS[ID])
		if not check(q.state.workers[s].pos==p and q.state.workers[t].pos==p and q.state.workers[f].pos==p and q.state.workers[s].target==NEAR,"F5 precise loaded fractional position"):return
		press(KEY_DOWN,false)
		if not check(payload_ok(s,t,f) and stock==[g.sim.ore,g.sim.crystals],"no extra material or role changes"):return
		print("CARRIER_CURSOR_F5_LOADED_OK position=",p," saved heading=",g.world.follow_cursor_direction(s)," next=",w.target," slots=",t,"/",f," tick=",g.sim.elapsed_ticks)
	elif "cold" in args:
		var q:=Save.read_slot(g.PRACTICE_SLOTS[ID])
		if not check(w.cell==MIDDLE and w.target==NEAR and w.pos==q.state.workers[s].pos and payload_ok(s,t,f),"exact middle edge and loaded positions cold"):return
		if not check(g._follow_held_key==KEY_NONE,"cold process has no phantom held input"):return
		# Let the exact one saved edge finish; extra time may not move the
		# ship beyond NEAR even though the old input was still held at F5.
		if not sail_until(s,t,f,func():return w.state=="idle" and w.cell==NEAR,"saved second edge completes"):return
		for i in 90:frame_step()
		if not check(w.state=="idle" and w.cell==NEAR and payload_ok(s,t,f),"cold no further unrequested step"):return
		# Real top-view route and designated shoreline unloading still work.
		key(KEY_F1);g._process(0.)
		if not check(pick_rig(g.world.fleets[s],w.cell,s),"cold actual selection"):return
		if not command_ground(FAR):return
		if not sail_until(s,t,f,func():return w.state=="idle" and w.cell==FAR,"normal water movement to far bank"):return
		if not command_ground(LAND):return
		if not check(not w.has("carrier_passenger") and g.sim.workers[t].cell==LAND and w.carrier_foot_passenger==f,"actual first unload truck only"):return
		if not command_ground(LAND):return
		if not check(w.carrier_foot_passenger==f and g.sim.workers[f].state=="carrier_stowed","occupied shore rejects second unload"):return
		if not check(pick_rig(g.world.fleets[t],LAND,t),"actual truck pick"):return
		if not command_ground(Vector2i(13,7)):return
		if not until(func():return g.sim.workers[t].cell==Vector2i(13,7) and g.sim.workers[t].state=="idle","move truck off shore"):return
		if not check(pick_rig(g.world.fleets[s],w.cell,s),"actual boat pick to unload foot"):return
		if not command_ground(LAND):return
		if not check(not w.has("carrier_foot_passenger") and g.sim.workers[f].cell==LAND and g.sim.workers[f].state=="idle" and not g.sim.finished,"actual separate foot unload"):return
		# Existing practice concludes only when the actual foot reaches its objective.
		if not move(f,Campaign.CARRIER_PRACTICE_EXIT):return
		if not check(g.sim.finished and g.hud._victory.visible and g.completed.is_empty() and g.completed_practices==[ID] and stock==[g.sim.ore,g.sim.crystals] and g.sim.workers.size()==4 and w.water_paid_crystals==4,"normal victory, original crew/receipt/stock, independent optional practice"):return
		print("CARRIER_CURSOR_COLD_VICTORY_OK ship=",w.cell," truck=",g.sim.workers[t].cell," foot=",g.sim.workers[f].cell," stock=",stock)
	else:
		quit(2);return
	quit(0)

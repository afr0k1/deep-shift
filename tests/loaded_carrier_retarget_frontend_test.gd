extends "res://tests/m11_empty_rider.gd"
const NOTE:="user://loaded_carrier_route.bin"
# Right-click uses terrain picking, not left-click's miner exclusion. Rotate
# the normal orbit when a high wall hides the landing from the current side.
func command_ground(c:Vector2i):
	focus(c)
	for turn in 72:
		g.world.render(g.sim,0.)
		for z in [0.,.32,-.32]:
			for x in [0.,.32,-.32]:
				var at:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,.04,c.y+z))
				if not Rect2(Vector2(8,10),Vector2(root.size)-Vector2(16,20)).has_point(at) or g.world._pick(at)!=c:continue
				var received:=[false]
				var watch:=func(cell):received[0]=cell==c
				g.world.ground_command.connect(watch)
				for down in [true,false]:
					var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
				g.world.ground_command.disconnect(watch)
				if received[0]:return
		key(KEY_Q)
	assert(false,"water/shore ground command not visible: "+str(c))
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var args:=OS.get_cmdline_user_args()
	var a:int=g.sim.workers.find_custom(func(k):return k.vehicle=="cargo_carrier")
	assert(g.current_id in ["m11","m20"] and a>=0)
	var w:Dictionary=g.sim.workers[a]
	var slots:Array=[int(w.carrier_passenger)]
	if g.current_id=="m11":slots.append(int(w.carrier_foot_passenger))
	assert(g.sim.workers[slots[0]].vehicle==("small_truck" if g.current_id=="m11" else "small_digger"))
	for j in slots:assert(g.sim.workers[j].state=="carrier_stowed" and g.sim.workers[j].pos==w.pos)
	assert(w.state=="direct_move");var p:Vector2=w.pos;var anchor:Vector2i=w.cell
	var east:=Vector2i(11,10) if g.current_id=="m11" else Vector2i(24,14)
	if "cold" in args:
		var file:=FileAccess.open(NOTE,FileAccess.READ);var d:Dictionary=file.get_var();file.close()
		assert([w.pos,w.path,w.target,g.sim.elapsed_ticks,slots]==d.motion and d.stock==[g.sim.ore,g.sim.crystals])
		var prev:=p;var first:=true
		for frame_no in 500:
			g._process(1./30.)
			var delta:Vector2=Vector2(w.pos)-prev
			assert(delta.length()<.201 and (absf(delta.x)<.001 or absf(delta.y)<.001))
			if first and delta.length()>.001:
				assert(signf(delta.x)==(-1. if "reverse" in args else 1.));first=false
			prev=w.pos
			for i in slots:assert(g.sim.workers[i].pos==w.pos and g.sim.workers[i].cell==w.cell)
			if w.state=="idle":break
		assert(not first and w.state=="idle" and w.cell==d.motion[2])
		g.world.render(g.sim,0.);assert(pick_rig(g.world.fleets[a],a))
		if w.cell!=east:
			command_ground(east);clock_until("all payloads arrive on eastern water",func():return w.state=="idle" and w.cell==east,40.)
		assert(not g.sim.finished and g.sim.workers[slots[0]].state=="carrier_stowed")
		var shore:=east+Vector2i.RIGHT
		command_ground(shore);g._process(0.)
		assert(not w.has("carrier_passenger") and g.sim.workers[slots[0]].cell==shore)
		if slots.size()==2:
			assert(g.sim.workers[slots[1]].state=="carrier_stowed" and w.carrier_foot_passenger==slots[1])
			command_ground(shore);assert(w.has("carrier_foot_passenger"))
			assert(pick_rig(g.world.fleets[slots[0]],slots[0]));command_ground(shore+Vector2i.RIGHT)
			clock_until("truck clears landing cell",func():return g.sim.workers[slots[0]].state=="idle" and g.sim.workers[slots[0]].cell==shore+Vector2i.RIGHT,15.)
			assert(pick_rig(g.world.fleets[a],a));command_ground(shore)
			assert(not w.has("carrier_foot_passenger") and g.sim.workers[slots[1]].cell==shore)
		else:
			clock_until("ferried original scout actually contacts HQ",func():return g.sim.finished,12.)
			assert(g.sim.recovered_hq and g.sim.workers[slots[0]].cell==g.sim.hq_cell)
		print("LOADED_CARRIER_COLD_OK ",g.current_id," slots=",slots," ",args," ashore=",shore);quit();return
	assert(w.target==east)
	# If the previous F5 landed close to a centre, let the actual ferry make
	# enough progress that a waypoint reset would clearly move the entire deck.
	if Vector2(w.pos).distance_to(Vector2(w.cell))<.2:
		clock_until("loaded ferry between surveyed water cells",func():return Vector2(w.pos).distance_to(Vector2(w.cell))>.30 and w.state=="direct_move",5.)
	p=w.pos;anchor=w.cell
	print("CARRIER_EDGE_START ",g.current_id," pos=",p," anchor=",anchor," path=",w.path," slots=",slots)
	assert(p.x>anchor.x+.1 and absf(p.y-anchor.y)<.001)
	assert(pick_rig(g.world.fleets[a],a))
	var target:Vector2i=anchor if "reverse" in args else east
	var t:int=g.sim.elapsed_ticks;var fog:Dictionary=g.sim.revealed.duplicate();var stock:Array=[g.sim.ore,g.sim.crystals]
	command_ground(target);g._process(0.)
	print("LOADED_CARRIER_DISPLACEMENT ",g.current_id," ",p," -> ",w.pos," payload positions=",slots.map(func(j):return g.sim.workers[j].pos)," target=",w.target)
	assert(w.target==target and g.sim.elapsed_ticks==t and g.sim.revealed==fog and stock==[g.sim.ore,g.sim.crystals])
	for i in slots:assert(g.sim.workers[i].pos==w.pos)
	if "old" in args:
		assert(w.pos==Vector2(anchor) and p.distance_to(w.pos)>.1)
		print("LOADED_CARRIER_OLD_SNAP ",g.current_id," distance=",p.distance_to(w.pos));quit();return
	assert(w.pos==p and w.path.front()==(anchor if "reverse" in args else anchor+Vector2i.RIGHT))
	key(KEY_SPACE);for k in 18:g._process(1./30.)
	assert(w.pos==p and g.sim.elapsed_ticks==t);key(KEY_SPACE)
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.state.workers[a].pos==p and slot.state.workers[a].target==target)
	for i in slots:assert(slot.state.workers[i].pos==p)
	if "reverse" in args:
		for wrong in ["center","diagonal","beyond","repeat","hidden","skip","detach"]:
			var bad:Dictionary=slot.duplicate(true);var q:Dictionary=bad.state.workers[a]
			match wrong:
				"center":q.pos=Vector2(anchor)
				"diagonal":q.pos=Vector2(anchor)+Vector2(.2,.2)
				"beyond":q.pos=Vector2(anchor)+Vector2(1.2,0.)
				"repeat":q.path.append(anchor)
				"hidden":bad.state.revealed.erase(anchor+Vector2i.RIGHT)
				"skip":q.path=[anchor,anchor+Vector2i(-2,0)];q.target=q.path.back()
				"detach":bad.state.workers[slots[0]].pos=Vector2(anchor)
			if wrong!="detach":
				for i in slots:bad.state.workers[i].pos=q.pos
			assert(Save._prepare(bad).is_empty(),wrong)
	var file:=FileAccess.open(NOTE,FileAccess.WRITE);file.store_var({"motion":[p,w.path,w.target,t,slots],"stock":stock});file.close()
	print("LOADED_CARRIER_SAVED ",g.current_id," ",args," payloads=",slots.size());quit()

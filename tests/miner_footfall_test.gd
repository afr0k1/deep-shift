extends SceneTree
## Native camera and actual rendered minifigure: footsteps consume real gait
## contacts, not frames, animation timers, or commands.
const View := preload("res://game/mine_view.gd")
const Sim := preload("res://game/mine_sim.gd")
const Walk := preload("res://game/visual/miner_walk_art.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var view := View.new()
	root.add_child(view)
	var s=Sim.new()
	s.load_mission({"rows":["...............","BW.............","..............."],"goal":99})
	# Unpowered roadway is still hard footing. A rubble cell takes precedence.
	s.roads[Vector2i(3,1)]=false
	s.cells[Vector2i(5,1)]="rubble"
	s.roads[Vector2i(5,1)]=false
	s.request_move(0,Vector2i(8,1))
	var events: Array = []
	view.miner_footfall.connect(func(cell,kind): events.append([cell,kind]))
	view.render(s)
	assert(events.is_empty())
	for i in 135:
		s.advance(Sim.STEP)
		view.render(s)
		var count := events.size()
		view.render(s) # render without advancing sim, never duplicates contact
		assert(events.size()==count)
		if s.workers[0].state == "idle":
			break
	# Roughly one genuine contact per .31 tile on this seven-tile route.
	assert(events.size()>=20 and events.size()<=25)
	assert(events.any(func(event): return event[1]=="ground"))
	assert(events.any(func(event): return event==[Vector2i(3,1),"road"]))
	assert(events.any(func(event): return event==[Vector2i(5,1),"rubble"]))
	for i in 30: view.render(s)
	var last := events.size()
	var suit := view.miners[0].get_node("Suit") as Node3D
	var walk := Walk.new()
	# PI/2 is right, 3PI/2 is left. Wrapping phase through TAU isn't a contact.
	for phase in [PI*.5-.05,PI*1.5-.05,TAU-.05]:
		suit.set_meta("walk_phase",phase)
		suit.set_meta("walk_weight",1.0)
		walk.pose(suit,.02,Sim.STEP,true)
		var foot := int(suit.get_meta("walk_contact",0))
		assert(foot==(0 if phase>5.0 else (1 if phase<PI else -1)))
		if foot != 0:
			assert(walk.take_contact(suit).is_finite() and not walk.take_contact(suit).is_finite())

	# A resumed stride crosses on its first movement tick after a stop. Its
	# contact is distance-driven even while the visual blend weight is small.
	for hz in [5,30,60,120]:
		suit.set_meta("walk_phase",PI*.5-.05)
		suit.set_meta("walk_weight",0.0)
		suit.set_meta("since_walk_step",1.0)
		walk.pose(suit,.02,1.0/hz,true)
		assert(walk.take_contact(suit).is_finite())
		walk.pose(suit,0.0,1.0/hz,true)
		assert(not walk.take_contact(suit).is_finite())

	var worker: Dictionary = s.workers[0]
	worker.cell=Vector2i(8,1)
	worker.pos=Vector2(worker.cell)
	view.render(s)
	for state in ["idle","queued","teleporting","direct_move"]:
		suit.set_meta("walk_phase",PI*.5-.021)
		suit.set_meta("walk_weight",1.0)
		worker.state=state
		if state=="direct_move": view.animation_paused=true
		worker.pos.x += .07
		view.render(s)
		assert(events.size()==last)
	view.animation_paused=false
	worker.state="direct_move"
	suit.set_meta("walk_phase",PI*.5-.021)
	suit.set_meta("walk_weight",1.0)
	worker.pos.x += 3.0
	view.render(s)
	assert(events.size()==last, "teleport/reset deltas do not step")
	var angles := view.cam.rotation
	view.cam.look_at(view.cam.global_position+Vector3.UP,Vector3.FORWARD)
	suit.set_meta("walk_phase",PI*.5-.021)
	suit.set_meta("walk_weight",1.0)
	worker.pos.x += .04
	view.render(s)
	assert(events.size()==last, "outside the camera frustum")
	view.cam.rotation=angles
	suit.set_meta("walk_phase",PI*.5-.021)
	suit.set_meta("walk_weight",1.0)
	s.fog_enabled=true
	s.revealed.clear()
	worker.pos.x += .04
	view.render(s)
	assert(events.size()==last, "hidden by fog")
	s.fog_enabled=false
	worker.vehicle="small_digger"
	suit.set_meta("walk_phase",PI*.5-.021)
	suit.set_meta("walk_weight",1.0)
	worker.pos.x += .04
	view.render(s)
	assert(events.size()==last, "no footsteps from the seated driver")
	view.free()
	await process_frame
	print("MINER_FOOTFALL_NATIVE_OK: alternating contact, surfaces, no idle/queue/pause/warp/fog/mounted or off-camera sound")
	quit()

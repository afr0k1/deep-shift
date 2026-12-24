extends "support/screen_player.gd"
const CUE="engine_air_loop"
var driver:=-1
var cap:=AudioEffectCapture.new()
var monitor:int
func go():
	root.size=Vector2i(800,480) if "small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);assert(Campaign.entry("m12",g.completed).unlocked);await launch_row(11)
	assert(g.current_id=="m12" and g.sim.crystals==4 and not g.sim.finished)
	g.set_process(false);g._process(0.)
	await shot("opening");_measure_camera(4)
	cell(Vector2i(2,8),KEY_3);cell(Vector2i(2,7),KEY_5);cell(Vector2i(2,9),KEY_4)
	cell(Vector2i(2,7),KEY_1);g._process(0.);await process_frame
	var train=g.hud._transport_action;assert(train.is_visible_in_tree() and not train.disabled)
	input_click(train.get_global_rect().get_center());clock_until("trained driver",func():return g.sim.workers.any(func(w):return w.get("driver",false)),30.)
	key(KEY_1);var vehicles:Button=g.hud._page_buttons.vehicles
	assert(vehicles.is_visible_in_tree());input_click(vehicles.get_global_rect().get_center());var purchase:Button=g.hud._tools["vehicle_scout"][0]
	assert(purchase.is_visible_in_tree());input_click(purchase.get_global_rect().get_center())
	assert(g.mode=="vehicle_scout");input_click(screen_cell(Vector2i(2,9)))
	clock_until("scout landed",func():return g.sim.workers.any(func(w):return w.vehicle=="hover_scout"),45.)
	for gate in [Vector2i(10,4),Vector2i(11,4)]:
		cell(gate,KEY_1);clock_until("dry crossing",func():return g.sim.cells[gate] in ["floor","rubble"],45.)
	driver=g.sim.workers.find_custom(func(w):return w.vehicle=="hover_scout")
	assert(driver>=0);assert(select_rig())
	await shot("boarding");_measure_camera(5)
	var from:Vector2=g.sim.workers[driver].pos
	right(Vector2i(10,8))
	assert(g.sim.workers[driver].state!="direct_move" and g.sim.workers[driver].pos==from)
	
	var gap:=Vector2i(10,6)
	assert(g.sim.cells[gap]=="water")
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:assert(g.sim.revealed.has(gap+d))
	var old:bool=OS.get_cmdline_user_args()[0].begins_with("--fogbefore")
	assert(not g.sim.revealed.has(gap))
	assert(not g.sim.revealed.has(Vector2i(23,14)) and not g.sim.revealed.has(Vector2i(23,13)))
	var known:int=g.sim.revealed.size()
	assert(not g.sim._route(g.sim.base,gap,false) and g.sim.workers[driver].state!="direct_move")
	right(Vector2i(15,9));assert(g.sim.workers[driver].state=="direct_move")
	for i in 10:g._process(.20)
	var snapshots:=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers.duplicate(true),g.sim.revealed.duplicate()]
	for pair in [[KEY_F1,"top"],[KEY_F2,"shoulder"],[KEY_F3,"eye"]]:
		key(pair[0]);g.world.render(g.sim,0.0);assert(g.world.view_mode==pair[1])
		assert(g.world.kinds[gap]=="fog" and not g.world.terrain.has(gap))
		assert(g.world._unknown_cap.is_visible_in_tree() and g.world.kinds[Vector2i(23,14)]=="fog")
		await shot("m12-"+str(pair[1]))
	assert(snapshots==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.workers,g.sim.revealed])
	# Test-only substitutions: render must not reveal a different hidden terrain.
	var original: String = g.sim.cells[gap]
	var signature: int = hash(g.world._unknown_cap.mesh.surface_get_arrays(0))
	for alternate in ["water","floor","wall","crystal","lava","ore","solid_rock"]:
		g.sim.cells[gap]=alternate
		g.world.render(g.sim,0.0)
		assert(g.world.kinds[gap]=="fog" and not g.world.terrain.has(gap))
		assert(hash(g.world._unknown_cap.mesh.surface_get_arrays(0))==signature)
		assert(g.sim.revealed==snapshots[3])
	g.sim.cells[gap]=original
	var generator = preload("res://game/visual/unknown_cap_art.gd")
	var fixture := {gap:"fog"}
	for side in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:fixture[gap+side]="water"
	assert(generator.wet_islands(fixture).has(gap))
	fixture[gap+Vector2i.UP]="floor";assert(generator.wet_islands(fixture).has(gap))
	fixture[gap+Vector2i.DOWN]="floor";assert(not generator.wet_islands(fixture).has(gap))
	fixture[gap+Vector2i.DOWN]="water";fixture.erase(gap+Vector2i.UP);assert(not generator.wet_islands(fixture).has(gap))
	print("M12_WATER_GAP_RENDER_OK old=",old," known=",known," worker=",g.sim.workers[driver].pos," gap neighbours ",g.sim.cells[gap+Vector2i.LEFT],"/",g.sim.cells[gap+Vector2i.UP],"/",g.sim.cells[gap+Vector2i.RIGHT],"/",g.sim.cells[gap+Vector2i.DOWN]," native=",DisplayServer.get_name())
	g.queue_free();await process_frame;await process_frame;quit()

func select_rig()->bool:
	key(KEY_1)
	var pos:Vector3=g.world.fleets[driver].global_position
	for attempt in 12:
		for y in [.34,.52,.7,1.,.1]:
			for x in [0.,.20,-.20]:
				var p:Vector2=g.world.cam.unproject_position(pos+Vector3(x,y,0.))
				var tile=g.world._pick(p)
				if g.world._pick_vehicle(p,g.world._pick_distance_sq,tile)==driver:
					input_click(p)
					if g._selected_vehicle==driver:return true
		key(KEY_Q);g.world.render(g.sim,0.)
	return false
func right(c:Vector2i):
	var p:=screen_cell(c);assert(p.is_finite(),str(c))
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=pressed;root.push_input(e,true)

func _measure_camera(minimum:int):
	var hits:=0
	var targets:=[Vector2i(2,8),Vector2i(2,7),Vector2i(2,9),Vector2i(10,4),Vector2i(11,4)]
	for c in targets:
		var p:=screen_cell(c)
		if p.is_finite() and not g.hud.blocks_crew_pointer(p):hits+=1
	assert(hits>=minimum)
	var w:Dictionary=g.sim.workers[maxi(0,driver)];var f:=Vector3(float(w.pos.x),0,float(w.pos.y));var cp:Camera3D=g.world.cam
	print("M12_WORKSCALE size=",root.size," key_hits=",hits,"/5 refheight=",cp.unproject_position(f).distance_to(cp.unproject_position(f+Vector3.UP*.83))," zoom=",g.world.zoom)

extends "res://tests/m11_empty_rider.gd"
const NEAR:=Vector2i(7,9)
const NEAR_WATER:=Vector2i(7,10)
const FAR:=Vector2i(12,5)
const FAR_WATER:=Vector2i(11,5)
const GAP1:=Vector2i(4,8)
const GAP2:=Vector2i(6,8)
const GATE:=Vector2i(10,3)
const ROAD1:=Vector2i(11,3)
const ROAD2:=Vector2i(12,4)

func dig(c:Vector2i):
	focus(c);cell(c,KEY_1)
func build(kind:String,c:Vector2i):
	focus(c)
	if g.sim.workers.any(func(w):return w.cell==c and w.state!="idle"):
		clock_until("worker physically frees site or finishes current job",func():return not g.sim.workers.any(func(w):return w.cell==c and w.state!="idle"),24.)
	if g.sim.workers.any(func(w):return w.cell==c):
		for dir in [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]:
			var n:Vector2i=c+dir
			if g.sim.cells.get(n)!="floor" or not g.sim.revealed.has(n):continue
			var ix:int=g.sim.workers.find_custom(func(w):return w.cell==c)
			g.hud.select_mode("dig");g.world.miner_pressed.emit(ix)
			move_at(n);clock_until("worker clears intended site",func():return g.sim.workers[ix].state=="idle" and g.sim.workers[ix].cell==n,16.)
			break
	act(kind,c);g._process(0.)
	print("DUAL_BUILD ",kind," ",c," ore=",g.sim.ore," EC=",g.sim.crystals," msg=",g.sim.message)
	if kind=="road":assert(g.sim.roads.get(c,false))
	else:assert(g.sim.structures.get(c,{}).get("powered",false))

func choose_empty(at:Vector2i):
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_rider"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	focus(at);var pt:=screen_cell(at);assert(pt.is_finite())
	input_click(pt);g._process(0.);await process_frame

func select_hull(c:Vector2i):
	key(KEY_1);focus(c)
	var rig:Node3D=g.world.parked[c];var bb:AABB=rig.get_meta("pick_bounds")
	for turn in 72:
		g.world.render(g.sim,0.)
		for y in [.2,.45,.6,.8]:
			for x in [-.2,0.,.2]:
				for z in [-.3,0.,.3]:
					var at:Vector2=g.world.cam.unproject_position(rig.to_global(bb.get_center()+Vector3(x,y,z)))
					var tile:Vector2i=g.world._pick(at)
					if g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,tile)==c:
						input_click(at)
						if g._selected_parked==c:return
		key(KEY_Q)
	assert(false,"actual hull not selectable "+str(c))

func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "prepare" in args:
		assert(Campaign.entry("m11",g.completed).unlocked);await launch_row(10,true);g.set_process(false);g._process(0.)
		assert(g.sim.ore==15 and g.sim.crystals==0 and not g.sim.structures[FAR].powered)
		for c in [Vector2i(2,6),Vector2i(4,6),Vector2i(6,6),Vector2i(5,7),GAP2,Vector2i(5,9),Vector2i(6,4)]:dig(c)
		clock_until("six genuine crystals and the shore ore",func():return g.sim.crystals==6 and g.sim.ore==16,105.)
		build("power_station",GAP1);build("support_station",GAP2)
		assert(g.sim.oxygen_rate()==0.)
		for c in [GATE,ROAD1,ROAD2]:
			dig(c);clock_until("dry crossing opens at "+str(c),func():return g.sim.cells[c]=="floor" and not g.sim.piles.has(c),45.)
		build("teleport_pad",GATE);build("road",ROAD1);build("road",ROAD2)
		assert(g.sim.structures[FAR].powered and g.sim.ore==8)
		focus(NEAR);g.hud.select_mode("docks")
		while g._dock_facing!=Vector2i.DOWN:g.hud.dock_orientation_requested.emit()
		print("DUAL_NEAR_PREVIEW ",g.sim.preview_dock_footprint(NEAR,Vector2i.DOWN))
		act("docks",NEAR);assert(g.sim.construction_sites.has(NEAR))
		clock_until("last eight ore physically delivered to second dock",func():return g.sim.structures.get(NEAR,{}).get("powered",false),95.)
		assert(g.sim.ore==0 and g.sim.crystals>=3 and g.sim.oxygen_rate()==0. and g.sim.structures[FAR].powered)
		for c in [Vector2i(3,3),Vector2i(5,3)]:dig(c)
		clock_until("both boats are affordable, not yet purchased",func():return g.sim.crystals>=5 and g.sim.queued.is_empty() and g.sim.workers.all(func(w):return w.state=="idle"),65.)
		key(KEY_F5);assert(Save.read_slot().state.structures.has(NEAR))
		print("M11_TWO_REAL_PORTS_READY ore=",g.sim.ore," stock=",g.sim.crystals," air=",g.sim.oxygen_remaining," wet=",NEAR_WATER,"/",FAR_WATER)
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m11" and g.sim.structures[NEAR].powered and g.sim.structures[FAR].powered==("second" not in args))
	if "buy" in args:
		var stock:int=g.sim.crystals
		await choose_empty(NEAR);await choose_empty(FAR)
		print("DUAL_PAID_VIEW ",g.sim.parked_vehicles," state=",g.sim.message)
		assert(g.sim.parked_vehicles.has(NEAR_WATER) and g.sim.parked_vehicles.has(FAR_WATER) and g.sim.crystals==stock-4)
		assert(g.sim.workers.all(func(w):return not w.get("sailor",false)))
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles.size()==2)
		print("M11_TWO_PAID_EMPTY_HULLS ",stock,"->",g.sim.crystals);quit();return
	if "crews" in args:
		assert(g.sim.parked_vehicles.size()==2)
		var stock:int=g.sim.crystals
		await toggle(FAR)
		assert(not g.sim.structures[FAR].powered and g.sim.structures[NEAR].powered)
		for p in [FAR_WATER,NEAR_WATER]:
			select_hull(p);var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled and b.text=="Моряк")
			input_click(b.get_global_rect().get_center());await process_frame
		clock_until("first real sailor trains and boards near hull; dark far hull waits",func():return g.sim.workers.any(func(w):return w.vehicle=="rapid_rider" and w.ferry_home==NEAR_WATER),60.)
		assert(g.sim.parked_vehicles[FAR_WATER].get("driver_requested",false) and g.sim.workers.filter(func(w):return w.get("sailor",false)).size()==1)
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles.size()==1)
		print("M11_TWO_SAILORS_FIRST_COLD_READY stock=",stock," at=",g.sim.elapsed_ticks)
		quit();return
	if "second" in args:
		var ix:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider" and w.ferry_home==NEAR_WATER)
		assert(ix>=0 and g.sim.workers[ix].state=="idle" and not g.sim.structures[FAR].powered and g.sim.parked_vehicles[FAR_WATER].get("driver_requested",false))
		var stock:int=g.sim.crystals;var crew:int=g.sim.workers.size()
		await toggle(FAR)
		clock_until("one second qualifying course despite first mounted sailor",func():return g.sim.workers.any(func(w):return w.state=="training_sailor"),12.)
		var j:int=g.sim.workers.find_custom(func(w):return w.state=="training_sailor")
		assert(j!=ix and not g.sim.workers[j].get("sailor",false))
		clock_until("distinct qualified sailor aboard the far boat",func():return g.sim.workers[j].vehicle=="rapid_rider" and g.sim.workers[j].ferry_home==FAR_WATER,60.)
		assert(g.sim.workers[ix].vehicle=="rapid_rider" and g.sim.workers[ix].ferry_home==NEAR_WATER and g.sim.crystals==stock and g.sim.workers.size()==crew and g.sim.parked_vehicles.is_empty())
		assert(g.sim.workers.filter(func(w):return w.get("sailor",false)).size()==2 and g.sim.water_rescued==0)
		key(KEY_F5);assert(Save.read_slot().state.workers.filter(func(w):return w.vehicle=="rapid_rider").size()==2)
		print("M11_TWO_SAILORS_BOARDED near=",ix," far=",j," stock=",stock," count=",crew);quit();return
	assert(false,"required stage")

extends "res://tests/m17_m19_standard_camera_routes.gd"
## M17: a new crystal in a miner's hands, not a balance adjusted by the test.
var receipts:Array=[]
var store_pulses:Array=[]
func listen():
	g.sim.resource_handled.connect(func(cue,where):
		if cue in ["store_crystal_seat","deposit_crystal","deposit_ore"]:receipts.append([cue,where]))
	g.sim.depot_crystal_delivered.connect(func(where):store_pulses.append(where))
func pick(target:Vector2i,kind:String)->int:
	if not g.sim.piles.has(target):
		point(target)
		clock_until("loose "+kind,func():return g.sim.piles.get(target,{}).get(kind,0)>0,50.)
	g.hud.select_mode("collect");point(target,KEY_NONE)
	clock_until("physical pickup "+kind,func():return carrier(kind)>=0,40.)
	return carrier(kind)
func carrier(kind:String)->int:
	return g.sim.workers.find_custom(func(w):return w.state=="hauling" and w.vehicle=="" and w.cargo==kind and w.cargo_units==[kind])
func station()->Vector2i:
	for p in g.sim.structures:
		if g.sim.structures[p].kind=="power_station":return p
	return Vector2i(-1,-1)
func inspect_brief(has_route:bool):
	var t:int=g.sim.elapsed_ticks
	key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.paused)
	assert(g.pause_menu._brief_text.text.contains("прямо на электростанцию")==has_route)
	key(KEY_F4)
	assert(not g.paused and not g.pause_menu.visible and g.sim.elapsed_ticks==t)
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	g=Game.instantiate();root.add_child(g);await process_frame
	if "resume" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		g.set_process(false);g._process(0.);listen()
		assert(g.current_id=="m17" and station()!=Vector2i(-1,-1))
		inspect_brief("baseline" not in args)
		var k:=carrier("crystal");assert(k>=0)
		if "two-plants" in args:
			var first:=station()
			var second:Vector2i=g.sim.base+Vector2i.DOWN
			assert(g.sim.crystals==2 and g.sim.ore==5)
			var blocking:int=g.sim.workers.find_custom(func(w):return w.cell==second)
			if blocking>=0:
				assert(g.sim.workers[blocking].state=="idle")
				g.hud.select_mode("dig");g.world.miner_pressed.emit(blocking);g.world.ground_command.emit(second+Vector2i.DOWN)
				clock_until("worker clears southern building site",func():return g.sim.workers[blocking].cell!=second,2.)
			point(second,KEY_3)
			assert(second!=first and g.sim.structures.get(second,{}).get("kind","")=="power_station")
			var support:=Vector2i(-1,-1)
			for offset in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i(1,-1),Vector2i(-1,-1),Vector2i(1,1),Vector2i(-1,1)]:
				var p:Vector2i=g.sim.base+offset
				if not g.sim._construction_terms(p,"support_station").has("error"):support=p;break
			assert(support!=Vector2i(-1,-1))
			point(support,KEY_5)
			assert(g.sim.structures.get(support,{}).get("kind","")=="support_station" and g.sim.crystals==0 and g.sim.ore==1)
			clock_until("first plant receives from zero reserve",func():return g.sim.crystals==1,35.)
			assert(receipts==[["deposit_crystal",first]] and store_pulses.is_empty())
			k=pick(Vector2i(5,12),"crystal")
			assert(g.sim.workers[k].path.back()==second and g.sim.crystals==1)
			key(KEY_F5)
			assert(Save.read_slot().state.workers[k].path.back()==second)
			print("TWO_GENERATORS_OK first received stock 0→1; southern ore-field courier physically selected ",second," over ",first)
			quit();return
		var prev:int=g.sim.crystals
		var credit:int=g.sim.delivered_crystals
		var target:Vector2i=g.sim.base if "baseline" in args else (g.sim.base+Vector2i.DOWN if "south" in args else station())
		assert(g.sim.workers[k].path.back()==target)
		clock_until("actual deposit",func():return g.sim.crystals>prev,35.)
		assert(g.sim.crystals==prev+1 and g.sim.delivered_crystals==credit+1 and g.sim.workers[k].cell==target)
		var cue:="store_crystal_seat" if target==g.sim.base else "deposit_crystal"
		assert(receipts==[[cue,target]] and store_pulses==([target] if target==g.sim.base else []),str([receipts,store_pulses]))
		var ore_before:int=g.sim.ore
		var o:=pick(Vector2i(7,6),"ore")
		assert(g.sim.workers[o].path.back()==g.sim.base and g.sim.ore==ore_before)
		clock_until("ordinary ore committed at store",func():return g.sim.ore>ore_before,35.)
		assert(g.sim.workers[o].cell==g.sim.base and receipts.back()==["deposit_ore",g.sim.base] and g.sim.crystals==prev+1)
		print("GENERATOR_INTAKE_COLD_OK ",args," delivered #",k," at ",target," cue ",cue,"; ordinary ore at ",g.sim.base,"; one stock credit")
		quit();return
	await launch_row(16,true);g.set_process(false);g._process(0.);listen()
	assert(g.current_id=="m17" and station()==Vector2i(-1,-1))
	inspect_brief("baseline" not in args)
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(not g.sim.auto_collect)
	clock_until("prior collection cleared",func():return g.sim.workers.all(func(w):return w.state not in ["collecting","hauling"]),30.)
	var prev:int=g.sim.crystals
	var k:=pick(Vector2i(2,2),"crystal")
	assert(g.sim.workers[k].path.back()==g.sim.base and g.sim.crystals==prev)
	clock_until("first crystal physically at Tool Store",func():return g.sim.crystals>prev,35.)
	assert(receipts.back()==["store_crystal_seat",g.sim.base] and g.sim.workers[k].cell==g.sim.base)
	var p:=Vector2i(-1,-1)
	for offset in [Vector2i.UP,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN]:
		var place:Vector2i=g.sim.base+offset
		if not g.sim._construction_terms(place,"power_station").has("error"):p=place;break
	assert(p!=Vector2i(-1,-1))
	point(p,KEY_3)
	assert(station()==p and g.sim.structures[p].powered,g.sim.message)
	prev=g.sim.crystals
	k=pick(Vector2i(6,2),"crystal")
	var destination:Vector2i=g.sim.workers[k].path.back()
	print("AFTER REAL GENERATOR ",p," worker=",k," from=",g.sim.workers[k].cell," destination=",destination," stock=",prev)
	assert(destination==(g.sim.base if "baseline" in args else p))
	assert(g.sim.crystals==prev)
	key(KEY_F5)
	assert(Save.read_slot().state.workers[k].cargo=="crystal" and Save.read_slot().state.workers[k].path.back()==destination)
	if "baseline" not in args:
		var slot:Dictionary=Save.read_slot()
		for issue in ["floor","jump","ore","refund","empty","flag","wrong_type","wrong_station"]:
			var bad:Dictionary=slot.duplicate(true)
			var miner:Dictionary=bad.state.workers[k]
			match issue:
				"floor":miner.path.pop_back()
				"jump":miner.path=[destination]
				"ore":miner.cargo="ore";miner.cargo_units=["ore"]
				"refund":miner.refund_crystals=1
				"empty":miner.cargo_units=[]
				"flag":bad.state.resource_priority.erase("field_crystal_intake")
				"wrong_type":bad.state.resource_priority.field_crystal_intake=1
				"wrong_station":bad.state.structures[destination].kind="support_station"
			assert(Save._write_data(bad,"user://bad_intake.rrs")==ERR_INVALID_DATA,"accepted "+issue)
	print("GENERATOR_INTAKE_WRITE_OK ",args," no plant: store; after paid plant: ",destination," from ",g.sim.workers[k].cell)
	quit()

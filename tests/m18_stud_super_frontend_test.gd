extends "res://tests/m18_stud_refinery_frontend_test.gd"
const ExtraRoad:=Vector2i(4,7)
func choose_pad()->Array:
	for front in [Vector2i(3,7),ExtraRoad]:
		for face in [Vector2i.DOWN,Vector2i.UP]:
			var p:Vector2i=front-face
			var terms:Dictionary=g.sim._construction_terms(p,"super_teleport",face)
			if not terms.has("error") or String(terms.error).contains("20 руды"):return [p,face]
	return []
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m18" and s.structures[FIRST].powered)
	if "vehicle-cold" in a:
		var i:int=s.workers.find_custom(func(w):return w.vehicle=="loader_dozer")
		assert(i>=0 and s.workers[i].driver and s.crystals==0 and s.studs==0 and s.workers.filter(func(w):return w.vehicle=="loader_dozer").size()==1)
		var launch:Vector2i=s.workers[i].cell;assert(s.structures[launch].kind=="super_teleport")
		var lane:Vector2i=launch+s.structures[launch].super_facing
		g.hud.select_mode("dig");g.world.render(s,0.)
		var rig:Node3D=g.world.fleets[i];var box:AABB=rig.get_meta("pick_bounds")
		for angle in 12:
			var pixel:Vector2=g.world.cam.unproject_position(rig.to_global(box.get_center()))
			input_click(pixel)
			if g._selected_vehicle==i:break
			key(KEY_Q);g.world.render(s,0.)
		assert(g._selected_vehicle==i)
		var dest:=screen_cell(lane);assert(dest.is_finite())
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=dest;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		clock_until("drive the purchased dozer off its apron",func():return s.workers[i].cell==lane and s.workers[i].state=="idle",10.)
		assert(s.workers[i].cell==lane and s.crystals==0 and s.studs==0 and s.workers[i].driver and s.workers[i].vehicle=="loader_dozer")
		print("SUPER_BLOCK_COLD_DOZER_DRIVES_OK same driver ",i," from ",launch," to live road ",lane," no second charge")
		if "win" in a:
			var gate:=Vector2i(21,12);survey_toward(gate);order(gate,Vector2i.UP,"dig")
			clock_until("eastern gallery opened on the paid-pad route",func():return s.cells[gate] in ["floor","rubble"],65.)
			var before_win:=false
			for wave in 140:
				if s.finished or s.failed:break
				var jobs:Array=s.revealed.keys().filter(func(v):return s.cells.get(v)=="crystal" and not s.queued.has(v) and s._route(s.base,v,true)!=null)
				jobs.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
				for tile in jobs.slice(0,maxi(0,10-s.queued.size())):order(tile,Vector2i.UP,"dig")
				for step in 110:
					if s.finished or s.failed:break
					g._process(1./30.);frame+=1
					if s.crystals==34:assert(not s.finished and not g.hud._victory.visible);before_win=true
			assert(before_win and s.finished and not s.failed and s.crystals==35 and g.hud._victory.visible and s.workers[i].vehicle=="loader_dozer")
			print("SUPER_BLOCK_FUNDED_VICTORY_OK real stock 0 after vehicle -> 34 -> 35, delivered=",s.delivered_crystals," air=",s.oxygen_remaining)
		quit();return
	if "vehicle" in a:
		var platforms:Array=s.structures.keys().filter(func(v):return s.structures[v].kind=="super_teleport")
		assert(platforms.size()==1)
		var pad:Vector2i=platforms[0];var dir:Vector2i=s.structures[pad].super_facing;var side:Vector2i=pad+s.super_side(dir)
		assert(s.geology_apron_owner(side)==pad and s.crystals==3 and s.studs==0 and s.structures[pad].powered)
		var samples:Array=s.revealed.keys().filter(func(v):return s.cells.get(v)=="crystal" and s._route(s.base,v,true)!=null)
		samples.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		assert(not samples.is_empty());order(samples[0],dir,"dig")
		clock_until("fund a separate vehicle from an actual deposit",func():return s.crystals>=4,65.)
		if not s.workers.any(func(w):return w.get("driver",false)):
			order(pad,dir,"vehicle_loader_dozer")
			assert(s.crystals==4 and not s.workers.any(func(w):return w.vehicle=="loader_dozer" or w.state=="boarding") and s.message.contains("водител"))
			order(Vector2i(1,6),dir,"dig");assert(g.hud._transport_action.is_visible_in_tree() and not g.hud._transport_action.disabled)
			input_click(g.hud._transport_action.get_global_rect().get_center());await process_frame
			clock_until("train an actual driver at Air Station",func():return s.workers.any(func(w):return w.get("driver",false) and w.state=="idle"),25.)
		var reserve:int=s.crystals
		order(pad,dir,"vehicle_loader_dozer")
		assert(s.crystals==reserve-4 and s.workers.any(func(w):return w.state=="boarding"))
		clock_until("driver boards dozer delivered to the bought pad",func():return s.workers.any(func(w):return w.vehicle=="loader_dozer"),25.)
		var i:int=s.workers.find_custom(func(w):return w.vehicle=="loader_dozer")
		assert(s.workers[i].driver and s.geology_apron_owner(s.workers[i].cell)==pad and g.world.fleets[i].find_child("Blade",true,false)!=null)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[i].vehicle=="loader_dozer" and slot.state.structures[pad].super_facing==dir)
		print("SUPER_BLOCK_ACTUAL_DOZER_OK independent cost ",reserve," to ",s.crystals,", driver ",i,", vehicle ",s.workers[i].cell," heavy pad ",pad);quit();return
	if "finish" in a or "cancel" in a:
		var jobs:Array=s.construction_sites.keys().filter(func(v):return s.construction_sites[v].kind=="super_teleport");assert(jobs.size()==1)
		var p:Vector2i=jobs[0];var entry:Dictionary=s.construction_sites[p];var facing:Vector2i=entry.super_facing
		var side:Vector2i=p+s.super_side(facing);var cash:int=s.ore;var ec:int=s.crystals
		assert(entry.delivered==1 and entry.total==6 and s.studs==0 and ec==3 and s.geology_apron_owner(side)==p)
		if "cancel" in a:
			order(side,facing,"super_teleport")
			assert(not s.construction_sites.has(p) and s.studs==4 and s.crystals==ec+2 and s.ore==cash and s.geology_apron_owner(side)==side)
			assert(s.roads[side+facing] and s.roads[p+facing]);print("SUPER_BLOCK_COLD_CANCEL_OK side releases footprint, exact refund 4 + 2");quit();return
		var loads:Array=[]
		var resources:Array=[]
		s.resource_handled.connect(func(cue,k):
			if cue in ["deposit_ore","store_ore_seat","deposit_crystal","store_crystal_seat"]:resources.append([cue,k]))
		s.construction_audio_event.connect(func(material,where):
			if where==p and material in ["construction_stud","construction_crystal"]:loads.append(material))
		clock_until("all remaining equipment for real large pad",func():return s.structures.get(p,{}).get("powered",false),45.)
		print("SUPER_DELIVERY_TRACE paid_raw=",cash," now=",s.ore," EC=",[ec,s.crystals]," blocks=",s.studs," trips=",loads," independent deposits=",resources)
		assert(loads.count("construction_stud")==3 and loads.count("construction_crystal")==2 and s.studs==0 and s.crystals==ec)
		assert(resources.all(func(e):return e==["deposit_ore",s.base]) and s.ore==cash+resources.size())
		assert(s.geology_apron_owner(side)==p and s.roads[side+facing] and s.roads[p+facing])
		key(KEY_F5);assert(Save.read_slot().state.structures[p].super_facing==facing)
		print("SUPER_BLOCK_COLD_COMPLETE_OK full four cells ",p," ",facing," all real loads ",loads," paid once");quit();return
	assert(s.studs==3 and s.crystals==5 and s.ore==0 and s.structures[Vector2i(1,6)].level==2)
	for seam in [Vector2i(5,6),Vector2i(7,6),Vector2i(7,8),Vector2i(8,8),Vector2i(1,3)]:
		if s.revealed.has(seam) and s.cells.get(seam)=="ore":order(seam,Vector2i.DOWN,"dig")
	clock_until("real local ore for the approach",func():return s.ore>=1,80.)
	order(ExtraRoad,Vector2i.DOWN,"road");assert(s.roads.get(ExtraRoad,false),s.message)
	var pads:=choose_pad();print("SUPER_BUDGET actual candidates=",pads," raw=",s.ore," roads=",s.roads," crew=",s.workers.map(func(w):return [w.cell,w.state]))
	assert(not pads.is_empty())
	var p:Vector2i=pads[0];var facing:Vector2i=pads[1];order(p,facing,"super_teleport")
	assert(not s.structures.has(p) and not s.construction_sites.has(p) and s.studs==3)
	if "old" not in a:assert(s.message.contains("4 блока") and s.message.contains("2 кристалла"))
	if s.ore<5:
		survey_toward(Vector2i(10,7));order(Vector2i(10,7),facing,"dig")
		clock_until("open passage to eastern ore",func():return s.cells[Vector2i(10,7)] in ["floor","rubble"],45.)
		survey_toward(Vector2i(11,10))
		if s.cells[Vector2i(11,10)]=="ore":order(Vector2i(11,10),facing,"dig")
	clock_until("five raw ore physically arrive",func():return s.ore>=5,90.)
	order(FIRST,Vector2i.UP,"dig");input_click(g.hud._refinery_action.get_global_rect().get_center())
	clock_until("fourth block transferred to store",func():return s.studs==4,75.)
	var cash:int=s.ore;assert(cash<20);order(p,facing,"super_teleport")
	var label:Label=g.hud._tools["super_teleport"][2]
	if "old" in a:
		assert(not s.resource_priority.has("field_stud_super") and not s.construction_sites.has(p) and not s.structures.has(p) and not label.text.contains("блок"))
		print("SUPER_BLOCK_HISTORIC_OK four actual blocks not retroactive, two real approach roads");quit();return
	assert(label.text=="4 блока + 2 кр." and s.studs==0 and s.ore==cash and s.crystals==3 and s.construction_sites[p].total==6)
	clock_until("first of six carried to the full pad",func():return s.construction_sites[p].delivered>0,30.)
	assert(s.construction_sites[p].delivered==1);key(KEY_F5)
	var slot:=Save.read_slot();assert(slot.mission_id=="m18" and slot.state.construction_sites[p].studs==4)
	for issue in ["cost","raw","three","wrong_total","flag","facing","points"]:
		var x:Dictionary=slot.duplicate(true);var q:Dictionary=x.state.construction_sites[p]
		match issue:
			"cost":q.crystals=3;q.total=7
			"raw":q.ore=1;q.total=7
			"three":q.studs=3;q.total=5
			"wrong_total":q.total=7
			"flag":x.state.resource_priority.erase("field_stud_super")
			"facing":q.erase("super_facing")
			"points":x.state.roads.erase(p+facing)
		assert(Save._prepare(x).is_empty())
	print("SUPER_BLOCK_MID_OK six items, two approach roads, 7 damaged receipts rejected ",p," ",facing);quit()

extends "res://tests/campaign_field_belt_frontend_test.gd"
## Four genuine casts at the old refinery fund a distinct second, occupied-frame factory.
const FIRST:=Vector2i(2,9)
func choose_anchor()->Array:
	for front in [Vector2i(3,7),Vector2i(2,8)]:
		for direction in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]:
			var p:Vector2i=front-direction
			if not g.sim._construction_terms(p,"ore_refinery",direction).has("error"):return [p,direction]
	return []
func order(p:Vector2i,direction:Vector2i,mode:String="ore_refinery"):
	g.hud.select_mode(mode)
	for j in 4:
		if mode not in ["ore_refinery","super_teleport"] or g._dock_facing==direction:break
		g.hud._dock_heading_button.pressed.emit()
	for i in 95:
		var at:Vector2=g.world.cam.unproject_position(Vector3(p.x,.45,p.y))
		if Rect2(330,120,570,360).has_point(at):break
		if at.x<330:key(KEY_LEFT)
		elif at.x>900:key(KEY_RIGHT)
		elif at.y<120:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	for j in 12:
		if screen_cell(p).is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	cell(p,KEY_NONE)
func survey_toward(goal:Vector2i):
	var s=g.sim
	var ix:int=s.workers.find_custom(func(w):return w.state=="idle" and w.vehicle=="")
	assert(ix>=0)
	for leg in 10:
		if s.revealed.has(goal):return
		var here:Vector2i=s.workers[ix].cell
		var closest:Vector2i=here
		for v:Vector2i in s.revealed:
			if s.cells.get(v) not in ["floor","rubble"] or v.distance_squared_to(goal)>=closest.distance_squared_to(goal):continue
			if s._route(here,v,false,false,false,true)!=null:closest=v
		assert(closest!=here,"cannot approach underground target "+str(goal))
		g.hud.select_mode("dig");g.world.miner_pressed.emit(ix);g.world.ground_command.emit(closest)
		clock_until("discover with actual walking miner",func():return s.revealed.has(goal) or s.workers[ix].cell==closest,40.)
	assert(s.revealed.has(goal))
func go():
	await setup()
	var args=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m18" and s.structures[FIRST].kind=="ore_refinery" and s.structures[FIRST].powered)
	if "operate" in args or "product" in args:
		var factories:Array=s.structures.keys().filter(func(p):return s.structures[p].kind=="ore_refinery" and p!=FIRST)
		assert(factories.size()==1)
		var second:Vector2i=factories[0];var dir:Vector2i=s.structures[second].refinery_facing
		assert(s.structures[second].powered and s.structures[FIRST].powered)
		if "product" in args:
			var ix:int=s.workers.find_custom(func(w):return w.target==second and w.state=="refinery_processing")
			assert(ix>=0 and s.workers[ix].refinery_inputs==5 and s.workers[ix].cell==second+dir and s.studs==0)
			clock_until("finished block in transit",func():return s.workers[ix].state=="refinery_output" and s.workers[ix].cargo=="stud",10.)
			assert(s.studs==0)
			clock_until("physical new stud at store",func():return s.studs==1,20.)
			assert(s.workers[ix].cell==s.base and s.crystals==2)
			print("REFINED_REFINERY_PRODUCT_OK cold press at ",second," then actual new block to ",s.base)
			quit();return
		print("BUDGET after second factory ore=",s.ore," stage=",s.staged_seam_remaining(Vector2i(1,3))," crew jobs=",s.workers.map(func(w):return [w.state,w.cargo,w.target]))
		var seam:=Vector2i(1,3)
		if s.staged_seam_remaining(seam)>0 and not s.queued.has(seam) and not s.workers.any(func(w):return w.state=="digging" and w.target==seam):
			order(seam,dir,"dig")
		var gate:=Vector2i(10,7);survey_toward(gate)
		if s.cells[gate]=="wall":order(gate,dir,"dig")
		clock_until("east gate dug",func():return s.cells[gate] in ["floor","rubble"],50.)
		for ore_seam in [Vector2i(11,10),Vector2i(20,14)]:
			survey_toward(ore_seam)
			assert(s.revealed.has(ore_seam) and s.cells[ore_seam]=="ore")
			order(ore_seam,dir,"dig")
		clock_until("five real ore units for paid second press",func():return s.ore>=5,80.)
		var ore_before:int=s.ore
		order(second,dir,"dig")
		assert(g._selected_structure==second and not g.hud._refinery_action.disabled)
		input_click(g.hud._refinery_action.get_global_rect().get_center());await process_frame
		assert(s.ore==ore_before-5 and s.studs==0)
		clock_until("second press actually processing five ore",func():return s.workers.any(func(w):return w.target==second and w.state=="refinery_processing" and w.refinery_inputs==5 and w.cell==second+dir and w.progress>.2),60.)
		assert(g.world._refinery_glows.has(second) and not g.world._refinery_glows.has(FIRST) and s.studs==0)
		key(KEY_F5)
		assert(Save.read_slot().state.workers.any(func(w):return w.target==second and w.state=="refinery_processing"))
		print("REFINED_REFINERY_CAST_SAVE_OK second=",second," real five ore, first refinery idle, remaining raw ",s.ore)
		quit();return
	if "complete" in args or "cancel" in args:
		var sites:Array=s.construction_sites.keys().filter(func(p):return s.construction_sites[p].kind=="ore_refinery")
		assert(sites.size()==1)
		var p:Vector2i=sites[0];var entry:Dictionary=s.construction_sites[p]
		var direction:Vector2i=entry.refinery_facing
		var prev:int=entry.delivered
		var ore_before:int=s.ore
		assert(prev==1 and entry.total==7 and s.studs==0 and s.crystals==2)
		if "cancel" in args:
			order(p-direction,direction)
			assert(not s.construction_sites.has(p) and s.studs==4 and s.crystals==5 and s.ore==ore_before and s.structures[FIRST].powered)
			assert(s.refinery_back_owner(p-direction)==p-direction and not s.workers.any(func(w):return w.supply_site==p))
			print("REFINED_REFINERY_CANCEL_OK via rear press, refund 4 blocks + 3 crystals once")
			quit();return
		var loads:Array=[]
		s.construction_audio_event.connect(func(material,where):
			if where==p and material in ["construction_stud","construction_crystal"]:loads.append(material))
		clock_until("second factory's seven physical supplies",func():return s.structures.get(p,{}).get("powered",false),60.)
		assert(s.structures[FIRST].powered and s.refinery_back_owner(p-direction)==p and s.studs==0 and s.crystals==2)
		assert(loads.count("construction_stud")==3 and loads.count("construction_crystal")==3)
		key(KEY_F5);assert(Save.read_slot().state.structures[p].refinery_facing==direction)
		print("REFINED_REFINERY_COMPLETE_OK cold ",prev," of 7 to two powered refineries ",FIRST," and ",p," loads ",loads)
		quit();return
	assert(s.crystals==5 and s.studs==4 and s.ore==0 and not s.construction_sites.values().any(func(b):return b.kind=="ore_refinery"))
	var where:=choose_anchor()
	assert(where.size()==2,str([s.roads,s.workers.map(func(w):return [w.cell,w.state])]))
	var p:Vector2i=where[0];var direction:Vector2i=where[1]
	var label:Label=g.hud._tools["ore_refinery"][2]
	order(p,direction)
	if "baseline" in args:
		assert(not s.construction_sites.has(p) and not s.structures.has(p) and s.studs==4 and s.crystals==5 and s.ore==0)
		assert(not label.text.contains("блок"))
		print("REFINED_REFINERY_OLD_REJECT_OK at ",p," facing ",direction,": ",s.message)
		quit();return
	assert(s.construction_sites.has(p) and label.text=="4 блока + 3 кр.",str([label.text,s.message]))
	var entry:Dictionary=s.construction_sites[p]
	assert(entry.studs==4 and entry.crystals==3 and entry.ore==0 and entry.total==7 and entry.delivered==0)
	assert(s.studs==0 and s.crystals==2 and s.refinery_back_owner(p-direction)==p)
	clock_until("first block at second refinery",func():return s.construction_sites[p].delivered>0,40.)
	key(KEY_F5)
	var slot:Dictionary=Save.read_slot()
	assert(slot.state.construction_sites[p].delivered==1)
	for issue in ["no_upgrade","three","five","ec","raw","footprint","road","refunded"]:
		var bad:Dictionary=slot.duplicate(true);var site:Dictionary=bad.state.construction_sites[p]
		match issue:
			"no_upgrade":bad.state.resource_priority.erase("field_stud_refinery")
			"three":site.studs=3;site.total=6
			"five":site.studs=5;site.total=8
			"ec":site.crystals=2;site.total=6
			"raw":site.ore=1;site.total=8
			"footprint":site.erase("refinery_facing")
			"road":bad.state.roads.erase(p+direction)
			"refunded":site.kind="power_station"
		assert(Save._write_data(bad,"user://bad_site.rrs")==ERR_INVALID_DATA,"accepted "+issue)
	print("REFINED_REFINERY_MID_OK actual site ",p," after first of 7; eight invalid receipts rejected")
	quit()
